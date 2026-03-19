// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./interfaces/ICURStaking.sol";
import "./interfaces/IsCUR.sol"

contract VeCURLock is Pausable, Ownable {
    IsCUR public immutable sCURToken;
    ICURStaking public immutable staking;
    INFTChecker public immutable nftChecker;

    
    uint256 private constant DURATION_30 = 30 days;
    uint256 private constant DURATION_90 = 90 days;
    uint256 private constant DURATION_180 = 180 days;
    uint256 private constant DURATION_365 = 365 days;
    uint256 private constant DURATION_730 = 730 days;
    
    uint256 private constant BONUS_30 = 115 * PRECISION;
    uint256 private constant BONUS_90 = 135 * PRECISION;
    uint256 private constant BONUS_180 = 165 * PRECISION;
    uint256 private constant BONUS_365 = 200 * PRECISION;
    uint256 private constant BONUS_730 = 250 * PRECISION;

    uint256 private constant PRECISION = 1e18;
    uint256 private constant MIN_LOCK_DURATION = 30 days;
    uint256 private constant MAX_LOCK_DURATION = 730 days;
    uint256 private constant MIN_BONUS_FACTOR = 1e18;
    uint256 private constant MAX_BONUS_FACTOR = 250 * PRECISION; 
    
    uint256 public totalLocked;

    struct LockInfo {
        uint256 amount;
        uint256 startTime;
        uint256 endTime;
        uint256 duration;
        uint256 bounsFactor;
        bool isLocked;
    }
    
    struct 

    mapping(address => LockInfo) public locks;
    
    event Locked(address indexed user, uint256 amount, uint256 duration, uint256 bonusFactor);
    event Unlocked(address indexed user, uint256 penalty);

    error ZreoSCUR();

    constructor(address _sCURToken, address _staking, address _nftChecker) {
        sCURToken = IsCUR(_sCURToken);
        staking = ICURStaking(_staking);
        nftChecker = INFTChecker(_nftChecker);
    }

    

    function lock(uint256 duration) public {
        //获得用户在矿池中质押的scur数量
        (,, uint256 depositedGauge,) = staking.getUserIfo(msg.sender);
        if(depositedGauge == 0) revert ZreoSCUR();
        //判断是否满足锁仓条件
        if(lock)
        //更新锁仓变量
        //进行锁仓
        //通知CURstaking更改权重
        //发送事件
    }

    function earlyUnlock(uint256 ) public {

    }

    function claim(address user) public(){

    }

    function bindNFT(address user) public {

    }
    function calculatePenalty(address user) public returns(uint256 penaltyAmount, uint256 returnAmount){

    }

    function getBonus(address user) public {
        if()
      
    }


    function pause() public onlyOwner {
        _pause();
    }

    function unpause() public onlyOwner {
        _unpause();
    }

}
