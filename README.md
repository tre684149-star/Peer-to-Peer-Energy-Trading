Peer-to-Peer Energy Trading Smart Contract
Contract Overview
The energy-trading.clar smart contract, built for the Stacks blockchain using Clarity, implements a decentralized marketplace for peer-to-peer energy trading. It enables small-scale renewable producers (e.g., solar owners) to sell excess energy directly to consumers, with oracle-verified metering data for production/consumption, automated STX payments, and transparent pricing. Liquidity pools fund trades and settlements, leveraging Stacks' Bitcoin anchoring for secure, scalable transactions.
Purpose
The contract addresses limitations in centralized energy markets by:

Allowing producers and consumers to register their capacity/demand.
Enabling producers to create trade offers with pricing.
Using oracles to settle trades based on actual metered energy (kWh).
Automating payments from liquidity pools to consumers upon settlement.

Data Structures
Maps

producers:

Key: { producer: principal }
Value:{
  capacity-kwh: uint,  ;; Max energy available (kWh)
  registered: bool     ;; Registration status
}


Tracks registered producers.


consumers:

Key: { consumer: principal }
Value:{
  demand-kwh: uint,    ;; Expected energy demand (kWh)
  registered: bool     ;; Registration status
}


Tracks registered consumers.


trades:

Key: { trade-id: uint }
Value:{
  producer: principal,     ;; Seller
  consumer: principal,     ;; Buyer
  amount-kwh: uint,        ;; Offered amount (kWh)
  price-per-kwh: uint,     ;; Price (STX per kWh)
  settled: bool            ;; Settlement status
}


Tracks active and settled trades.


liquidity-pool:

Key: { pool-id: uint }
Value:{
  total-funds: uint,       ;; Total deposited STX
  locked-funds: uint       ;; Reserved for active trades
}


Manages funds for settlements.



Variables

trade-counter: uint: Increments for new trades.
pool-counter: uint: Increments for new liquidity pools.
oracle-address: principal: Trusted oracle for metering data.
CONTRACT_OWNER: principal: Deployer with admin privileges.

Constants

Error codes: ERR_NOT_AUTHORIZED, ERR_NOT_REGISTERED, ERR_INSUFFICIENT_FUNDS, ERR_INVALID_TRADE, ERR_ALREADY_TRADE_ACTIVE, ERR_NOT_FOUND.

Functions
Public Functions

(deposit-liquidity (amount uint))

Purpose: Deposits STX into a liquidity pool for trade settlements.
Behavior: Transfers amount STX and updates/creates pool entry.
Errors: ERR_INSUFFICIENT_FUNDS (zero amount).
Example: (deposit-liquidity u1000).


(register-producer (capacity-kwh uint))

Purpose: Registers a producer with capacity.
Behavior: Stores capacity and sets registered to true.
Errors: ERR_INVALID_TRADE (zero capacity).
Example: (register-producer u500).


(register-consumer (demand-kwh uint))

Purpose: Registers a consumer with demand.
Behavior: Stores demand and sets registered to true.
Errors: ERR_INVALID_TRADE (zero demand).
Example: (register-consumer u300).


(create-trade (consumer principal) (amount-kwh uint) (price-per-kwh uint))

Purpose: Producer creates a trade offer.
Behavior: Validates registration and capacity, inserts trade.
Errors: ERR_NOT_REGISTERED, ERR_INVALID_TRADE (invalid params).
Example: (create-trade 'ST2... u200 u10).


(settle-trade (trade-id uint) (actual-kwh uint))

Purpose: Oracle settles based on metering (oracle-only).
Behavior: Calculates payment, transfers STX to consumer, marks settled.
Errors: ERR_NOT_AUTHORIZED, ERR_NOT_FOUND, ERR_INVALID_TRADE.
Example: (settle-trade u0 u150).


(set-oracle-address (new-oracle principal))

Purpose: Updates oracle (owner-only).
Errors: ERR_NOT_AUTHORIZED.
Example: (set-oracle-address 'ST2...).


(withdraw-liquidity (pool-id uint) (amount uint))

Purpose: Owner withdraws unlocked funds.
Errors: ERR_NOT_AUTHORIZED, ERR_NOT_FOUND, ERR_INSUFFICIENT_FUNDS.
Example: (withdraw-liquidity u0 u500).



Read-Only Functions

(get-producer (producer principal)): Retrieves producer details.
(get-consumer (consumer principal)): Retrieves consumer details.
(get-trade (trade-id uint)): Retrieves trade details.
(get-liquidity-pool (pool-id uint)): Retrieves pool details.

Security and Design Notes

Access Control: Oracles settle trades; owner manages oracle and withdrawals.
Fund Safety: Liquidity is held until settlement; payments only on verified kWh.
Limitations: Assumes trusted oracle for metering. Production: Use decentralized oracles.
Stacks Benefits: Bitcoin anchoring for immutable trades; fast STX settlements.

Future Enhancements

Dynamic pricing via auctions.
Multi-asset settlements (e.g., sBTC).
Dispute resolution for oracle data.
Integration with IoT metering devices.

License
MIT License. See LICENSE file for details.