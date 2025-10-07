// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title MultiSigFacet
 * @dev Multi-signature wallet facet for diamond contract
 * Implements all standard multisig functionality with diamond storage pattern
 */
contract MultiSigFacet {
    // Storage position for MultiSigFacet data
    bytes32 constant MULTISIG_STORAGE_POSITION = keccak256("diamond.multisig.storage");

    struct MultiSigStorage {
        // List of owners
        address[] owners;
        mapping(address => bool) isOwner;

        // Required number of confirmations
        uint256 requiredSignatures;

        // Transaction counter
        uint256 transactionCount;

        // Transaction details
        mapping(uint256 => Transaction) transactions;

        // Confirmation details
        mapping(uint256 => mapping(address => bool)) confirmations;

        // Owner index mapping for easier removal
        mapping(address => uint256) ownerIndex;

        // Whether the multisig has been initialized
        bool initialized;
    }

    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 confirmations;
        string description;
    }

    // Events
    event TransactionSubmitted(
        uint256 indexed txIndex,
        address indexed owner,
        address indexed to,
        uint256 value,
        bytes data,
        string description
    );

    event TransactionConfirmed(
        uint256 indexed txIndex,
        address indexed owner
    );

    event TransactionRevoked(
        uint256 indexed txIndex,
        address indexed owner
    );

    event TransactionExecuted(
        uint256 indexed txIndex,
        address indexed executor
    );

    event OwnerAdded(
        address indexed owner
    );

    event OwnerRemoved(
        address indexed owner
    );

    event RequirementChanged(
        uint256 previousRequirement,
        uint256 newRequirement
    );

    event MultiSigInitialized(
        address[] owners,
        uint256 requiredSignatures
    );

    // Modifiers
    modifier onlyOwner() {
        MultiSigStorage storage s = getMultiSigStorage();
        require(s.isOwner[msg.sender], "MultiSigFacet: caller is not an owner");
        _;
    }

    modifier txExists(uint256 _txIndex) {
        MultiSigStorage storage s = getMultiSigStorage();
        require(_txIndex < s.transactionCount, "MultiSigFacet: transaction does not exist");
        _;
    }

    modifier notExecuted(uint256 _txIndex) {
        MultiSigStorage storage s = getMultiSigStorage();
        require(!s.transactions[_txIndex].executed, "MultiSigFacet: transaction already executed");
        _;
    }

    modifier notConfirmed(uint256 _txIndex) {
        MultiSigStorage storage s = getMultiSigStorage();
        require(!s.confirmations[_txIndex][msg.sender], "MultiSigFacet: transaction already confirmed");
        _;
    }

    modifier confirmed(uint256 _txIndex) {
        MultiSigStorage storage s = getMultiSigStorage();
        require(s.confirmations[_txIndex][msg.sender], "MultiSigFacet: transaction not confirmed by caller");
        _;
    }

    /**
     * @dev Get multisig storage using diamond storage pattern
     */
    function getMultiSigStorage() internal pure returns (MultiSigStorage storage s) {
        bytes32 position = MULTISIG_STORAGE_POSITION;
        assembly {
            s.slot := position
        }
    }

    /**
     * @dev Initialize the multisig wallet
     * @param _owners Array of initial owner addresses
     * @param _requiredSignatures Number of required signatures for execution
     */
    function initialize(address[] memory _owners, uint256 _requiredSignatures) external {
        MultiSigStorage storage s = getMultiSigStorage();
        require(!s.initialized, "MultiSigFacet: already initialized");
        require(_owners.length > 0, "MultiSigFacet: owners required");
        require(_requiredSignatures > 0, "MultiSigFacet: required signatures must be greater than 0");
        require(_requiredSignatures <= _owners.length, "MultiSigFacet: required signatures cannot exceed number of owners");
        require(_owners.length <= 50, "MultiSigFacet: too many owners (max 50)");

        for (uint256 i = 0; i < _owners.length; i++) {
            address owner = _owners[i];
            require(owner != address(0), "MultiSigFacet: invalid owner");
            require(!s.isOwner[owner], "MultiSigFacet: owner not unique");

            s.owners.push(owner);
            s.isOwner[owner] = true;
            s.ownerIndex[owner] = s.owners.length - 1;
        }

        s.requiredSignatures = _requiredSignatures;
        s.initialized = true;

        emit MultiSigInitialized(_owners, _requiredSignatures);
    }

    /**
     * @dev Submit a new transaction for approval
     * @param _to Destination address
     * @param _value Amount of Ether to send
     * @param _data Transaction data payload
     * @param _description Description of the transaction
     * @return txIndex Index of the submitted transaction
     */
    function submitTransaction(
        address _to,
        uint256 _value,
        bytes memory _data,
        string memory _description
    ) external onlyOwner returns (uint256 txIndex) {
        MultiSigStorage storage s = getMultiSigStorage();
        require(_to != address(0), "MultiSigFacet: invalid destination address");

        txIndex = s.transactionCount;
        s.transactions[txIndex] = Transaction({
            to: _to,
            value: _value,
            data: _data,
            executed: false,
            confirmations: 1, // Creator automatically confirms
            description: _description
        });

        s.confirmations[txIndex][msg.sender] = true;
        s.transactionCount++;

        emit TransactionSubmitted(txIndex, msg.sender, _to, _value, _data, _description);
        emit TransactionConfirmed(txIndex, msg.sender);
    }

    /**
     * @dev Confirm a pending transaction
     * @param _txIndex Transaction index to confirm
     */
    function confirmTransaction(uint256 _txIndex)
        external
        onlyOwner
        txExists(_txIndex)
        notExecuted(_txIndex)
        notConfirmed(_txIndex)
    {
        MultiSigStorage storage s = getMultiSigStorage();
        Transaction storage transaction = s.transactions[_txIndex];

        s.confirmations[_txIndex][msg.sender] = true;
        transaction.confirmations++;

        emit TransactionConfirmed(_txIndex, msg.sender);

        // Auto-execute if enough confirmations
        if (transaction.confirmations >= s.requiredSignatures) {
            _executeTransaction(_txIndex);
        }
    }

    /**
     * @dev Revoke confirmation for a transaction
     * @param _txIndex Transaction index to revoke confirmation for
     */
    function revokeConfirmation(uint256 _txIndex)
        external
        onlyOwner
        txExists(_txIndex)
        notExecuted(_txIndex)
        confirmed(_txIndex)
    {
        MultiSigStorage storage s = getMultiSigStorage();
        Transaction storage transaction = s.transactions[_txIndex];

        s.confirmations[_txIndex][msg.sender] = false;
        transaction.confirmations--;

        emit TransactionRevoked(_txIndex, msg.sender);
    }

    /**
     * @dev Execute a confirmed transaction
     * @param _txIndex Transaction index to execute
     */
    function executeTransaction(uint256 _txIndex)
        external
        onlyOwner
        txExists(_txIndex)
        notExecuted(_txIndex)
    {
        MultiSigStorage storage s = getMultiSigStorage();
        Transaction storage transaction = s.transactions[_txIndex];

        require(transaction.confirmations >= s.requiredSignatures, "MultiSigFacet: insufficient confirmations");

        _executeTransaction(_txIndex);
    }

    /**
     * @dev Internal function to execute a transaction
     * @param _txIndex Transaction index to execute
     */
    function _executeTransaction(uint256 _txIndex) internal {
        MultiSigStorage storage s = getMultiSigStorage();
        Transaction storage transaction = s.transactions[_txIndex];

        transaction.executed = true;

        (bool success, ) = transaction.to.call{value: transaction.value}(transaction.data);
        require(success, "MultiSigFacet: transaction execution failed");

        emit TransactionExecuted(_txIndex, msg.sender);
    }

    /**
     * @dev Add a new owner to the multisig
     * @param _owner Address of the new owner
     */
    function addOwner(address _owner) external onlyOwner {
        MultiSigStorage storage s = getMultiSigStorage();
        require(_owner != address(0), "MultiSigFacet: invalid owner");
        require(!s.isOwner[_owner], "MultiSigFacet: owner already exists");
        require(s.owners.length < 50, "MultiSigFacet: too many owners");

        s.owners.push(_owner);
        s.isOwner[_owner] = true;
        s.ownerIndex[_owner] = s.owners.length - 1;

        emit OwnerAdded(_owner);
    }

    /**
     * @dev Remove an owner from the multisig
     * @param _owner Address of the owner to remove
     */
    function removeOwner(address _owner) external onlyOwner {
        MultiSigStorage storage s = getMultiSigStorage();
        require(s.isOwner[_owner], "MultiSigFacet: not an owner");
        require(s.owners.length > 1, "MultiSigFacet: cannot remove last owner");
        require(s.requiredSignatures <= s.owners.length - 1, "MultiSigFacet: cannot remove owner (would violate required signatures)");

        uint256 index = s.ownerIndex[_owner];
        address lastOwner = s.owners[s.owners.length - 1];

        // Move last owner to the position of the owner being removed
        s.owners[index] = lastOwner;
        s.ownerIndex[lastOwner] = index;

        // Remove the last element
        s.owners.pop();
        delete s.isOwner[_owner];
        delete s.ownerIndex[_owner];

        emit OwnerRemoved(_owner);
    }

    /**
     * @dev Change the required number of signatures
     * @param _requiredSignatures New required signature count
     */
    function changeRequirement(uint256 _requiredSignatures) external onlyOwner {
        MultiSigStorage storage s = getMultiSigStorage();
        require(_requiredSignatures > 0, "MultiSigFacet: required signatures must be greater than 0");
        require(_requiredSignatures <= s.owners.length, "MultiSigFacet: required signatures cannot exceed number of owners");

        uint256 previousRequirement = s.requiredSignatures;
        s.requiredSignatures = _requiredSignatures;

        emit RequirementChanged(previousRequirement, _requiredSignatures);
    }

    /**
     * @dev Get transaction details
     * @param _txIndex Transaction index
     * @return to Destination address
     * @return value Amount of Ether
     * @return data Transaction data
     * @return executed Whether transaction was executed
     * @return confirmations Number of confirmations
     * @return description Transaction description
     */
    function getTransaction(uint256 _txIndex)
        external
        view
        txExists(_txIndex)
        returns (
            address to,
            uint256 value,
            bytes memory data,
            bool executed,
            uint256 confirmations,
            string memory description
        )
    {
        MultiSigStorage storage s = getMultiSigStorage();
        Transaction storage transaction = s.transactions[_txIndex];

        return (
            transaction.to,
            transaction.value,
            transaction.data,
            transaction.executed,
            transaction.confirmations,
            transaction.description
        );
    }

    /**
     * @dev Get transaction confirmation status for an owner
     * @param _txIndex Transaction index
     * @param _owner Owner address
     * @return Whether the owner has confirmed the transaction
     */
    function getTransactionConfirmation(uint256 _txIndex, address _owner)
        external
        view
        txExists(_txIndex)
        returns (bool)
    {
        MultiSigStorage storage s = getMultiSigStorage();
        return s.confirmations[_txIndex][_owner];
    }

    /**
     * @dev Get the number of confirmations for a transaction
     * @param _txIndex Transaction index
     * @return Number of confirmations
     */
    function getTransactionConfirmations(uint256 _txIndex)
        external
        view
        txExists(_txIndex)
        returns (uint256)
    {
        MultiSigStorage storage s = getMultiSigStorage();
        return s.transactions[_txIndex].confirmations;
    }

    /**
     * @dev Get the list of all owners
     * @return Array of owner addresses
     */
    function getOwners() external view returns (address[] memory) {
        MultiSigStorage storage s = getMultiSigStorage();
        return s.owners;
    }

    /**
     * @dev Get the required number of signatures
     * @return Required signature count
     */
    function getRequiredSignatures() external view returns (uint256) {
        MultiSigStorage storage s = getMultiSigStorage();
        return s.requiredSignatures;
    }

    /**
     * @dev Get the total number of transactions
     * @return Transaction count
     */
    function getTransactionCount() external view returns (uint256) {
        MultiSigStorage storage s = getMultiSigStorage();
        return s.transactionCount;
    }

    /**
     * @dev Check if an address is an owner
     * @param _owner Address to check
     * @return Whether the address is an owner
     */
    function isOwnerAddress(address _owner) external view returns (bool) {
        MultiSigStorage storage s = getMultiSigStorage();
        return s.isOwner[_owner];
    }

    /**
     * @dev Get transactions that can be executed (have enough confirmations but not executed)
     * @return Array of transaction indices that are ready to execute
     */
    function getExecutableTransactions() external view returns (uint256[] memory) {
        MultiSigStorage storage s = getMultiSigStorage();
        uint256[] memory executableTxs = new uint256[](s.transactionCount);
        uint256 count = 0;

        for (uint256 i = 0; i < s.transactionCount; i++) {
            if (!s.transactions[i].executed && s.transactions[i].confirmations >= s.requiredSignatures) {
                executableTxs[count] = i;
                count++;
            }
        }

        // Resize array to remove empty slots
        uint256[] memory result = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            result[i] = executableTxs[i];
        }

        return result;
    }

    /**
     * @dev Get transactions pending confirmation for the caller
     * @return Array of transaction indices pending confirmation by caller
     */
    function getPendingTransactions() external view returns (uint256[] memory) {
        MultiSigStorage storage s = getMultiSigStorage();
        uint256[] memory pendingTxs = new uint256[](s.transactionCount);
        uint256 count = 0;

        for (uint256 i = 0; i < s.transactionCount; i++) {
            if (!s.transactions[i].executed &&
                s.isOwner[msg.sender] &&
                !s.confirmations[i][msg.sender]) {
                pendingTxs[count] = i;
                count++;
            }
        }

        // Resize array to remove empty slots
        uint256[] memory result = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            result[i] = pendingTxs[i];
        }

        return result;
    }
}
