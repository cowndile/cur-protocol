// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface ICURStaking {
    function stake(uint256 CURAmount) external;
    function unstake(uint256 sCURAmount) external;
    function enterGauge(uint256 sCURAmount) external;
    function exitGauge(uint256 sCURAmount) external;
    function updateUserWeight(address user) external;
    function getUserInfo(address user) external view returns (
        uint256 stakedCUR,
        uint256 stakedSCUR,
        uint256 depositedGauge,
        uint256 lastBonus
    );

    event Staked(address indexed user, uint256 CURAmount, uint256 sCURAmount);
    event UnStaked(address indexed user, uint256 sCURAmount, uint256 CURAmount);
    event EnterGauge(address indexed user, uint256 sCURAmount); 
    event ExitGauge(address indexed user, uint256 sCURAmount);
    event WeightUpdated(address indexed user, uint256 oldWeight, uint256 newWeight);

}