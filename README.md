Community Fund Smart Contract

A **Clarity-based smart contract** designed to manage **community-driven funding pools** on the **Stacks blockchain**.  
This contract enables transparent contribution, proposal submission, voting, and fund disbursement — ensuring decentralized governance for community initiatives.

---

Features

- **Decentralized Fund Pool** — Users can contribute STX tokens to the community fund.  
- **Proposal System** — Creators can submit project funding requests for review.  
- **Voting Mechanism** — Contributors can vote to approve or reject proposals.  
- **Secure Disbursement** — Funds are only released to approved proposals.  
- **Event Logging** — Records all contributions, votes, and fund transfers for transparency.  

---

Contract Overview

| Function | Description |
|-----------|--------------|
| `contribute(amount)` | Allows a user to deposit STX tokens into the community fund. |
| `submit-proposal(title, description, amount, recipient)` | Creates a new funding proposal. |
| `vote(proposal-id, approve)` | Allows contributors to vote on a proposal. |
| `finalize-proposal(proposal-id)` | Closes voting and determines if the proposal is approved. |
| `disburse-funds(proposal-id)` | Transfers funds to the recipient if approved. |

---

Technical Details

- **Language:** [Clarity](https://docs.stacks.co/write-smart-contracts/clarity)
- **Network:** Stacks Blockchain
- **Contract Name:** `community-fund.clar`
- **Dependencies:** None
- **Security:** Includes safeguards against re-entrancy and unauthorized fund withdrawals.

---

Testing

To run contract tests:

```bash
clarinet test
