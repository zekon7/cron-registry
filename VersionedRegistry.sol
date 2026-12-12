// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title VersionedRegistry
/// @notice Stores monotonically versioned string records under bytes32 keys.
/// @dev The contract is self-contained and has no imports.
interface IVersionedRegistry {
    function put(bytes32 key, string calldata value) external returns (uint64 version);
    function putMany(bytes32 key, string[] calldata values)
        external
        returns (uint64 firstVersion, uint64 lastVersion);
    function get(bytes32 key, uint64 version) external view returns (string memory);
    function latest(bytes32 key) external view returns (uint64 version, string memory value);
    function versionInfo(bytes32 key, uint64 version)
        external
        view
        returns (string memory value, uint64 storedAt);
    function versionCount(bytes32 key) external view returns (uint64);
    function hasKey(bytes32 key) external view returns (bool);
    function pause() external;
    function unpause() external;
    function transferOwnership(address newOwner) external;
}

/// @notice Versioned key-value registry with an owner-controlled write pause.
contract VersionedRegistry is IVersionedRegistry {
    struct Version {
        string value;
        uint64 storedAt;
    }

    struct KeyState {
        uint64 latestVersion;
        bool exists;
    }

    address public owner;
    bool public paused;
    uint256 public constant MAX_VALUE_BYTES = 4096;
    uint256 public constant MAX_BATCH_SIZE = 32;

    mapping(bytes32 => KeyState) private _states;
    mapping(bytes32 => mapping(uint64 => Version)) private _versions;

    event ValueStored(
        bytes32 indexed key,
        uint64 indexed version,
        address indexed writer,
        uint256 valueBytes
    );
    event Paused(address indexed account);
    event Unpaused(address indexed account);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error NotOwner(address caller);
    error ZeroAddress();
    error ContractPaused();
    error EmptyValue();
    error ValueTooLong(uint256 actual, uint256 maximum);
    error UnknownKey(bytes32 key);
    error UnknownVersion(bytes32 key, uint64 version);
    error BatchTooLarge(uint256 actual, uint256 maximum);
    error NoValues();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    modifier whenActive() {
        if (paused) revert ContractPaused();
        _;
    }

    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    /// @notice Stores a new value and returns its version.
    /// @param key Registry key.
    /// @param value Non-empty value, at most MAX_VALUE_BYTES.
    /// @return version New monotonically increasing version.
    function put(bytes32 key, string calldata value)
        external
        override
        whenActive
        returns (uint64 version)
    {
        version = _store(key, value);
    }

    /// @notice Stores multiple values for one key in order.
    /// @param key Registry key.
    /// @param values Values to append as successive versions.
    /// @return firstVersion Version assigned to the first value.
    /// @return lastVersion Version assigned to the last value.
    function putMany(bytes32 key, string[] calldata values)
        external
        override
        whenActive
        returns (uint64 firstVersion, uint64 lastVersion)
    {
        uint256 count = values.length;
        if (count == 0) revert NoValues();
        if (count > MAX_BATCH_SIZE) revert BatchTooLarge(count, MAX_BATCH_SIZE);
        firstVersion = _states[key].latestVersion + 1;
        for (uint256 i = 0; i < count; i++) {
            lastVersion = _store(key, values[i]);
        }
    }

    /// @notice Returns a specific stored version.
    function get(bytes32 key, uint64 version) external view override returns (string memory) {
        if (!_states[key].exists) revert UnknownKey(key);
        if (version == 0 || version > _states[key].latestVersion) {
            revert UnknownVersion(key, version);
        }
        return _versions[key][version].value;
    }

    /// @notice Returns latest version number and value.
    function latest(bytes32 key)
        external
        view
        override
        returns (uint64 version, string memory value)
    {
        KeyState storage state = _states[key];
        if (!state.exists) revert UnknownKey(key);
        version = state.latestVersion;
        value = _versions[key][version].value;
    }

    /// @notice Returns metadata for a specific version.
    function versionInfo(bytes32 key, uint64 version)
        external
        view
        override
        returns (string memory value, uint64 storedAt)
    {
        if (!_states[key].exists) revert UnknownKey(key);
        if (version == 0 || version > _states[key].latestVersion) {
            revert UnknownVersion(key, version);
        }
        Version storage item = _versions[key][version];
        return (item.value, item.storedAt);
    }

    /// @notice Returns the latest version and value for several keys.
    /// @param keys Registry keys to inspect.
    /// @return versions Latest version numbers.
    /// @return values Latest values.
    function latestMany(bytes32[] calldata keys)
        external
        view
        returns (uint64[] memory versions, string[] memory values)
    {
        uint256 count = keys.length;
        if (count > MAX_BATCH_SIZE) revert BatchTooLarge(count, MAX_BATCH_SIZE);
        versions = new uint64[](count);
        values = new string[](count);
        for (uint256 i = 0; i < count; i++) {
            bytes32 key = keys[i];
            KeyState storage state = _states[key];
            if (!state.exists) revert UnknownKey(key);
            versions[i] = state.latestVersion;
            values[i] = _versions[key][state.latestVersion].value;
        }
    }

    /// @notice Number of versions stored for a key.
    function versionCount(bytes32 key) external view override returns (uint64) {
        return _states[key].latestVersion;
    }

    /// @notice True when at least one version exists for the key.
    function hasKey(bytes32 key) external view override returns (bool) {
        return _states[key].exists;
    }

    /// @notice Pauses writes. Reads remain available.
    function pause() external override onlyOwner {
        paused = true;
        emit Paused(msg.sender);
    }

    /// @notice Resumes writes.
    function unpause() external override onlyOwner {
        paused = false;
        emit Unpaused(msg.sender);
    }

    /// @notice Transfers contract administration.
    function transferOwnership(address newOwner) external override onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        address previous = owner;
        owner = newOwner;
        emit OwnershipTransferred(previous, newOwner);
    }

    /// @dev Validates and appends one version.
    function _store(bytes32 key, string memory value) private returns (uint64 version) {
        uint256 size = bytes(value).length;
        if (size == 0) revert EmptyValue();
        if (size > MAX_VALUE_BYTES) revert ValueTooLong(size, MAX_VALUE_BYTES);
        KeyState storage state = _states[key];
        version = state.latestVersion + 1;
        state.latestVersion = version;
        state.exists = true;
        _versions[key][version] = Version({value: value, storedAt: uint64(block.timestamp)});
        emit ValueStored(key, version, msg.sender, size);
    }
}
