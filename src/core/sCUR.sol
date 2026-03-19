// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract sCUR is ERC20, ERC20Burnable, Pausable, Ownable, ReentrancyGuard{
    IERC20 public immutable CURToken;
    uint256 private constant INITIAL_EXCHANGE_RATE = 1e18;
    uint256 private constant PRECISION = 1e18;

    uint256 public currentExchangeRate;
    uint256 public totalUnderlying;
    
    event Mint(address indexed to, uint256 CURAmount, uint256 sCURAmount);
    event Redeem(address indexed to, uint256 CURAmount, uint256 sCURAmount);
    event UpdateExchangeRate(uint256 oldRate, uint256 newRate);

    error ZeroAddress();
    error ZeroAmount();
    error InsufficientUnderlying();
    error ScantBalance();
    error ExchangeRateCannotDecrease();

    constructor(address _curToken) ERC20("sCURToken", "sCUR") Ownable(msg.sender) {
        if(_curToken == address(0)) revert ZeroAddress();
        CURToken = IERC20(_curToken); 
        currentExchangeRate = INITIAL_EXCHANGE_RATE;
    }

  

    function mint(address to, uint256 CURAmount) public whenNotPaused nonReentrant returns(uint256 sCURAmount) {
        ///判断to是否是空地址
        ///判断是否CURAmount>0
        ///计算当前汇率 变更sCURAmount的数值
        ///铸造
        ///发送事件

        if(to == address(0)) revert ZeroAddress();
        if(CURAmount == 0) revert ZeroAmount();
         
        /// sCURAmount = (CURAmount * PRECISION) / currentExchangeRate
        sCURAmount = (CURAmount * PRECISION) / currentExchangeRate;
       
        if(sCURAmount == 0) revert ZeroAmount();
        totalUnderlying += CURAmount;
        
        _mint(to, sCURAmount);

        emit Mint(to, CURAmount, sCURAmount);

    }

    function redeem(address to,uint256 sCURAmount) public whenNotPaused nonReentrant returns(uint256 CURAmount) {
        ///判断to是否为空地址
        ///判断sCURAmount是否为零
        //判断余额是否大于sCURAmount没有足够的余额是不能赎回的
        ///计算当前汇率 
        //判断底层资产是否有足够的CUR退回
        //变更CURtoken的数据
        ///销毁
        ///发送赎回事件
        if(to == address(0)) revert ZeroAddress();
        if(sCURAmount == 0) revert ZeroAmount();

        uint256 balance = balanceOf(to);
        if(sCURAmount > balance) revert ScantBalance();
        
        CURAmount = sCURAmount * currentExchangeRate / PRECISION;
        if(totalUnderlying < CURAmount) revert InsufficientUnderlying();
        
        totalUnderlying -= CURAmount;

        _burn(to, sCURAmount);
        
        emit Redeem(to, CURAmount, sCURAmount); 

    }

    function updateExchangeRate(uint256 additionalCUR) public onlyOwner returns(uint256 newRate) {
        ///判断additionalCUR是否大于0 
        ///将additionalCUR加到底层资产中
        ///判断当前底层CUR是否为0
        ///判断当前兑换率是否小于新的兑换率
        ///更新底层兑换率
        ///发送事件
        if(additionalCUR == 0) revert ZeroAmount();
        uint256 oldRate = currentExchangeRate;
        
        totalUnderlying += additionalCUR;
        uint256 currentTotalSupply = totalSupply();

        if(currentTotalSupply > 0){
            newRate = totalUnderlying * PRECISION / currentTotalSupply;
        }else{
            newRate = oldRate;
        }

        if(newRate < oldRate) revert ExchangeRateCannotDecrease();

        currentExchangeRate = newRate;

        emit UpdateExchangeRate(oldRate, newRate);

    }

    function getExchangeRate() public view returns(uint256){
        return currentExchangeRate;

    }

    function pause() public onlyOwner {
        _pause();
    }

    function unpause() public onlyOwner {
        _unpause();
    }

    function _update(address from, address to, uint256 amount)
        internal
        whenNotPaused
        override
    {
        super._update(from, to, amount);
    }
}
