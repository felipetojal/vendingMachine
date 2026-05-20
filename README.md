# Decentralized Vending Machine

A secure, fully on-chain vending machine smart contract built with Solidity. This project demonstrates intermediate EVM concepts, strict accounting, and modern smart contract security patterns.

## Core Concepts & Security Patterns

This contract implements several critical security and design patterns:
* **Checks-Effects-Interactions (CEI):** Prevents Reentrancy attacks by strictly ordering state changes before external calls.
* **Pull over Push Payments:** Revenue and change are tracked via an internal accounting ledger rather than forced external transfers. This protects the contract from Denial of Service (DoS) attacks if the receiving address is a faulty smart contract.
* **Gas-Optimized Modifiers:** Validation logic is offloaded to `internal pure` functions to reduce bytecode size and deployment costs.
* **Custom Errors:** Replaces expensive `require` string reverts with gas-efficient custom errors.

## Features

* **Owner Admin Panel:** The contract owner can add, update, and delete items.
* **Exact Math & Change:** Users can send any amount of ETH. The contract calculates the exact cost, deducts the inventory, and credits the user's change.
* **Unified Withdrawal:** Both the owner's revenue and the users' change are safely withdrawn using the same `withdraw()` function.

## Contract Architecture

### Core Functions
* `addItem(string name, uint256 price, uint256 quant)`: Adds a new item to the machine. (Owner only).
* `buyItem(string name, uint256 quant)`: Payable function. Calculates cost, updates inventory, and credits change to the buyer and revenue to the owner.
* `withdraw()`: Allows any user (or the owner) to pull their accumulated credits/profits to their wallet.

### State Management
* `mapping(string => Item) public stock`: Maps item names to their struct data (name, price, quantity).
* `mapping(address => uint256) internal credits`: The master accounting ledger tracking who is owed what.

## Usage

Written in Solidity `^0.8.26`. Can be deployed to any EVM-compatible network.
