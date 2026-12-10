// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/AccessControl.sol";

contract MockAutonomousTreasury is AccessControl {
    enum OperationType {
        Transfer,
        Investment,
        Withdrawal,
        Swap,
        Stake,
        Unstake,
        Yield,
        Rebalance,
        Emergency
    }

    uint256 public opCount;

    function createOperation(
        OperationType _operationType,
        address _targetToken,
        uint256 _amount,
        address _recipient,
        bytes memory _operationData,
        string memory _description,
        uint256 _priority
    ) external returns (uint256) {
        opCount++;
        return opCount;
    }

    function executeOperation(uint256 _operationId) external {
        // Mock success
    }
}
