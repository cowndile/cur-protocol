// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract CURToken is ERC20, ERC20Burnable, Pausable, Ownable {
    uint256 public constant TOTAL_SUPPLY = 100000000 * 10 ** 18;
   
    error ZeroAddress();
    error InvalidAmount();
    
    constructor() ERC20("CURToken", "CUR") Ownable(msg.sender){
        _mint(msg.sender, TOTAL_SUPPLY);
    }

    function pause() public onlyOwner {
        _pause();
    }

    function unpause() public onlyOwner {
        _unpause();
    }

    function mint(address to, uint256 amount) public onlyOwner {
        if(to == address(0)) revert ZeroAddress();
        if(amount == 0) revert InvalidAmount();

        _mint(to, amount);
    }

    
    function _update(address from, address to, uint256 amount)
        internal
        whenNotPaused
        override
        
    {
        super._update(from, to, amount);
    }

 
}
