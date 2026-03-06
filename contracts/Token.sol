pragma solidity 0.7.0;

import "./IERC20.sol";
import "./IMintableToken.sol";
import "./IDividends.sol";
import "./SafeMath.sol";

contract Token is IERC20, IMintableToken, IDividends {
  // ------------------------------------------ //
  // ----- BEGIN: DO NOT EDIT THIS SECTION ---- //
  // ------------------------------------------ //
  using SafeMath for uint256;
  uint256 public totalSupply;
  uint256 public decimals = 18;
  string public name = "Test token";
  string public symbol = "TEST";
  mapping (address => uint256) public balanceOf;
  // ------------------------------------------ //
  // ----- END: DO NOT EDIT THIS SECTION ------ //  
  // ------------------------------------------ //
  
  // MAPPINGS
  // maps owner => spender => amount
  mapping(address => mapping(address => uint256)) private _allowances;

  // Holders list (1-based externally, 0-based internally)
  address[] private _holders;
  mapping(address => uint256) private _holderIndex; // 1-based index, 0 = not in list

  // Dividends
  mapping(address => uint256) private _withdrawableDividend;

  // HELPERS
  // 1-based index of token holders in _holders array. 0 means not a holder.
  function _addHolder(address addr) internal {
    if (_holderIndex[addr] == 0) {
      _holders.push(addr);
      _holderIndex[addr] = _holders.length; // 1-based index
    }
  }

  // Remove holder from list if balance is 0
  function _removeHolder(address addr) internal {
    uint256 idx = _holderIndex[addr];
    if (idx == 0) return;

    uint256 lastIdx = _holders.length;
    if (idx != lastIdx) {
      address last = _holders[lastIdx - 1];
      _holders[idx - 1] = last;
      _holderIndex[last] = idx;
    }
    _holders.pop();
    _holderIndex[addr] = 0;
  }

  // IERC20
  function allowance(address owner, address spender) external view override returns (uint256) {
    return _allowances[owner][spender];
  }

  function transfer(address to, uint256 value) external override returns (bool) {
    require(balanceOf[msg.sender] >= value, "Not enough balance");
    if(value == 0) return true;

    balanceOf[msg.sender] = balanceOf[msg.sender].sub(value);
    balanceOf[to] = balanceOf[to].add(value);
    
    if (balanceOf[to] > 0) _addHolder(to);
    if (balanceOf[msg.sender] == 0) _removeHolder(msg.sender);

    return true;
  }

  function approve(address spender, uint256 value) external override returns (bool) {
    _allowances[msg.sender][spender] = value;
    return true;
  }

  function transferFrom(address from, address to, uint256 value) external override returns (bool) {
    require(balanceOf[from] >= value, "Not enough balance");
    require(_allowances[from][msg.sender] >= value, "Not enough allowance");
    if(value == 0) return true;

    balanceOf[from] = balanceOf[from].sub(value);
    balanceOf[to] = balanceOf[to].add(value);
    // Decrease allowance
    _allowances[from][msg.sender] = _allowances[from][msg.sender].sub(value);
    
    if (balanceOf[to] > 0) _addHolder(to);
    if (balanceOf[from] == 0) _removeHolder(from);

    return true;
  }

  // IMintableToken
  function mint() external payable override {
    require(msg.value > 0, "Must send ETH to mint");

    balanceOf[msg.sender] = balanceOf[msg.sender].add(msg.value);
    totalSupply = totalSupply.add(msg.value);

    _addHolder(msg.sender);
  }

  function burn(address payable dest) external override {
    uint256 balance = balanceOf[msg.sender];
    balanceOf[msg.sender] = 0;
    totalSupply = totalSupply.sub(balance);

    _removeHolder(msg.sender);

    dest.transfer(balance);
  }

  // IDividends
  function getNumTokenHolders() external view override returns (uint256) {
    return _holders.length;
  }

  function getTokenHolder(uint256 index) external view override returns (address) {
    if (index == 0 || index > _holders.length) return address(0);
    return _holders[index - 1];
  }

  function recordDividend() external payable override {
    require(msg.value > 0, "Must send ETH to record dividend");
    require(_holders.length > 0, "No token holders");

    // Distribute dividend to holders according to their share of total supply
    for (uint256 i = 0; i < _holders.length; i++) {
        address holder = _holders[i];
        // first we multiply and then divide to avoid rounding to 0 for small balances
        // 90 * 100 / 150 = 60
        // 100 / 150 * 100 = 0 -> wrong!
        uint256 share = msg.value.mul(balanceOf[holder]).div(totalSupply);
        _withdrawableDividend[holder] = _withdrawableDividend[holder].add(share);
    }
  }

  function getWithdrawableDividend(address payee) external view override returns (uint256) {
    return _withdrawableDividend[payee];
  }

  function withdrawDividend(address payable dest) external override {
    uint256 amount = _withdrawableDividend[msg.sender];
    require(amount > 0, "No dividends to withdraw");

    _withdrawableDividend[msg.sender] = 0;
    dest.transfer(amount);
  }
}