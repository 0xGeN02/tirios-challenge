# Changes done

1. Set to local node version lts/iron (v20+)

    ```sh
    nvm use
    ```

2. Chaged form hardhat to foundry to create the smartcontracts
3. Added forge-std lib to work with contracts

    ```sh
    git submodule update --init --recursive
    ```

4. Added .vscode to set local compiler to match v0.7.0

## Possible improvements

- Upgrade Solidity compiler to `^0.8.0` to use [custom errors](https://soliditylang.org/blog/2021/04/21/custom-errors/) instead of string-based `require` messages. `Custom errors` are cheaper in gas because the error identifier is only 4 bytes (selector) vs. encoding an entire string.

Example:

```solidity
// 0.7.0 — string message, expensive
require(balanceOf[msg.sender] >= value, "Not enough balance");

// 0.8.0+ — custom error, cheaper and more verbose
error NotEnoughBalance(uint256 available, uint256 required);
revert NotEnoughBalance(balanceOf[msg.sender], value);
```
