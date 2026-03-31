// SPDX-License-Identifier: MIT
pragma solidity 0.8.9;

contract StandaloneSubmitTxs {
    uint256 public constant TOTAL_POOLED_ETHER = 8_631_821 ether;
    uint256 public constant TOTAL_SHARES = 7_081_065 ether;
    
    mapping(address => uint256) public totalDeposited;
    mapping(address => uint256) public totalSharesReceived;
    mapping(address => uint256) public transactionCount;
    
    function getSharesByPooledEth(uint256 _ethAmount) public pure returns (uint256) {
        return (_ethAmount * TOTAL_SHARES) / TOTAL_POOLED_ETHER;
    }
    
    function deposit() external payable {
        uint256 shares = getSharesByPooledEth(msg.value);
        totalDeposited[msg.sender] += msg.value;
        totalSharesReceived[msg.sender] += shares;
        transactionCount[msg.sender]++;
    }
    
    function batchDeposit(uint256 count, uint256 amount) external payable {
        require(msg.value >= count * amount, "Insufficient value");
        for (uint256 i = 0; i < count; i++) {
            uint256 shares = getSharesByPooledEth(amount);
            totalDeposited[msg.sender] += amount;
            totalSharesReceived[msg.sender] += shares;
            transactionCount[msg.sender]++;
        }
    }
    
    function getResults(address user) external view returns (
        uint256 deposited,
        uint256 sharesReceived,
        uint256 transactions,
        uint256 expectedShares,
        uint256 precisionLoss
    ) {
        deposited = totalDeposited[user];
        sharesReceived = totalSharesReceived[user];
        transactions = transactionCount[user];
        expectedShares = getSharesByPooledEth(deposited);
        precisionLoss = expectedShares > sharesReceived ? expectedShares - sharesReceived : 0;
    }
}


