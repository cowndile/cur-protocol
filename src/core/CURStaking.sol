// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./interfaces/IsCUR.sol";
import "./interfaces/IIncentiveGauge.sol";
import "./interfaces/IveCURLock.sol";

contract CURStaking is Pausable, Ownable, ReentrancyGuard {
    IERC20 public immutable CURToken;
    IsCUR public immutable sCURToken;
    IIncentiveGauge public gauge;
    IveCURLock public veLock;

    uint256 private constant PRECISION = 1e18;
    uint256 public totalStakedCUR;
    uint256 public weightedTotalStake;

    struct UserInfo {
        uint256 stakedCUR;
        uint256 stakedSCUR;
        uint256 depositedGauge;
        uint256 lastBonus;
    }

    mapping(address => UserInfo) public users;

    event Staked(address indexed user, uint256 CURAmount, uint256 sCURAmount);
    event UnStaked(address indexed user, uint256 sCURAmount, uint256 CURAmount);
    event EnterGauge(address indexed user, uint256 sCURAmount); 
    event ExitGauge(address indexed user, uint256 sCURAmount);
    event WeightUpdated(address indexed user, uint256 oldWeight, uint256 newWeight);

    error ZeroAmount();
    error InsufficientAmount();
    error InsufficientFreeSCUR();
    error InsufficientBalance();


    constructor(address _curToken, address _sCURToken, address _gauge, address _veLock) {
        CURToken = IERC20(_curToken);
        sCURToken = IsCUR(_sCURToken);
        gauge = IIncentiveGauge(_gauge);
        veLock = IveCURLock(_veLock);
    }

    function stake(uint256 CURAmount) public nonReentrant whenNotPaused {
        //判断CURAmount是否大于0
        if(CURAmount == 0) revert ZeroAmount();

        uint256 balance = CURToken.balanceOf(msg.sender);
        if(balance < CURAmount) revert InsufficientAmount();
        //计算应获得的sCUR
        uint256 exchangeRate = sCURToken.getExchangeRate();
        uint256 sCURAmount = (CURAmount * PRECISION) / exchangeRate;

        _updateUserWeight(msg.sender);
        //更新用户状态
        users[msg.sender].stakedSCUR += sCURAmount;
        users[msg.sender].stakedCUR += CURAmount;
        //更新全局变量
        totalStakedCUR += CURAmount;
        weightedTotalStake += sCURAmount;
        //铸造
        sCURToken.mint(msg.sender, sCURAmount);
        //转账CUR
        CURToken.transferFrom(msg.sender, address(this), CURAmount);
        //发送事件
        emit Staked(msg.sender, CURAmount, sCURAmount);


    }

    function unstake(uint256 sCURAmount) public nonReentrant whenNotPaused {
        //检查scur是否大于零
        if(sCURAmount == 0) revert ZeroAmount();

        //判断当前可赎回的scur < scuramount的数量
        uint256 freeSCUR = users[msg.sender].stakedSCUR - users[msg.sender].depositedGauge;
        if(freeSCUR < sCURAmount) revert InsufficientFreeSCUR();

        //计算当前兑换率可兑换的CUR数量
        uint256 exchangeRate = sCURToken.getExchangeRate();
        uint256 CURAmount = (sCURAmount * exchangeRate) / PRECISION;

        _updateUserWeight(msg.sender);

        //检查用户合约里的余额是否充足
        uint256 balance = CURToken.balanceOf(address(this));
        if(CURAmount > balance) revert InsufficientBalance();

        //更新用户状态
        users[msg.sender].stakedSCUR -= sCURAmount;
        users[msg.sender].stakedCUR -= CURAmount;
        //更新全局变量
        totalStakedCUR -= CURAmount;
        weightedTotalStake -= sCURAmount;
        //销毁
        sCURToken.burn(msg.sender, sCURAmount);
        //转账
        CURToken.transfer(msg.sender, CURAmount);
        //发送事件
        emit UnStaked(msg.sender, sCURAmount, CURAmount);
        
    }

    function enterGauge(uint256 sCURAmount) public nonReentrant whenNotPaused {
        //检查amount
        if(sCURAmount == 0) revert ZeroAmount();
        UserInfo storage userInfo = users[msg.sender];
        //计算可用的scur
        uint256 availableSCUR = userInfo.stakedSCUR - userInfo.depositedGauge;
        if(availableSCUR < sCURAmount) revert InsufficientAmount();
        //更新权重
        _updateUserWeight(msg.sender);
        //更新全局变量
        userInfo.depositedGauge += sCURAmount; 
        //更新全局加权总量
        uint256 currentBonus = veLock.getBonus(msg.sender);
        uint256 additionalWeight = (sCURAmount * currentBonus) / PRECISION;
        weightedTotalStake += additionalWeight;
        //通知矿池
        gauge.deposit(msg.sender, sCURAmount);
        //发送事件
        emit EnterGauge(msg.sender, sCURAmount);            
    
    }

    function exitGauge(uint256 sCURAmount) public nonReentrant whenNotPaused {
        //检查scuramount是否小于零
        if(sCURAmount == 0) revert ZeroAmount();
        //获得用户信息
        UserInfo storage userInfo = users[msg.sender];
        //计算可赎回的scur
        uint256 exitSCUR = userInfo.depositedGauge;
        if(exitSCUR < sCURAmount) revert InsufficientAmount();
        //更新权重
        _updateUserWeight(msg.sender);
        //更新全局变量
        userInfo.depositedGauge -= sCURAmount;
        //更新全局加权总量
        uint256 currentBonus = veLock.getBonus(msg.sender);
        uint256 currentWeight = (sCURAmount * currentBonus) / PRECISION;
        weightedTotalStake -= currentWeight;
        //通知矿池
        gauge.withdraw(msg.sender, sCURAmount);
        //发送事件
        emit ExitGauge(msg.sender, sCURAmount);

    }

    function updateUserWeight(address user) public {
        _updateUserWeight(user);
    }

    function _updateUserWeight(address user) internal {
        //获取用户信息
        UserInfo storage userInfo = users[user];
        //计算旧的加权贡献
        uint256 oldWeight = userInfo.stakedSCUR * userInfo.lastBonus / PRECISION;
        //获得新的加成系数 计算新的加成贡献
        uint256 newBonus = veLock.getBonus(user);
        uint256 newWeight = userInfo.stakedSCUR * newBonus / PRECISION;
        
        //更新全局变量
        weightedTotalStake = weightedTotalStake - oldWeight + newWeight;
        //记录新的加成系数
        userInfo.lastBonus = newBonus;
        //发送事件
        emit WeightUpdated(user, oldWeight, newWeight);

    }

    function getUserInfo(address user) public view returns (
        uint256 stakedCUR,
        uint256 stakedSCUR,
        uint256 depositedGauge,
        uint256 lastBonus
    ) {
        UserInfo storage userInfo = users[user];
        return (userInfo.stakedCUR, userInfo.stakedSCUR, userInfo.depositedGauge, userInfo.lastBonus);
    }


    function pause() public onlyOwner {
        _pause();
    }

    function unpause() public onlyOwner {
        _unpause();
    }


}
