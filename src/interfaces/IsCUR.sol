// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;
inter IsCUR{
    function mint(address to, uint256 CURAmount) external returns(uint256);
    function redeem(address to,uint256 sCURAmount) external returns(uint256);
    function updateExchangeRate(uint256 additionalCUR) external returns(uint256);
    function getExchangeRate() external view returns(uint256);

    event Mint(address indexed to, uint256 CURAmount, uint256 sCURAmount);
    event Redeem(address indexed to, uint256 CURAmount, uint256 sCURAmount);
    event UpdateExchangeRate(uint256 oldRate, uint256 newRate);

}
