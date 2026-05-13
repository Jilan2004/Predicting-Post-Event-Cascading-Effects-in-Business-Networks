# Predicting Post-Event Cascading Effects in Business Networks

**Paper:** *Predicting Post-Event Cascading Effects in Business Networks Using Graph Neural Networks and Temporal Modeling*

---

## Overview

When a disruption hits one company in a business network — a supplier bankruptcy, a financial shock, a logistics failure — the damage rarely stops there. It propagates through dependency links to other companies, triggering secondary and tertiary failures in a cascade effect that is difficult to anticipate.

This project presents a graph-based deep learning framework for predicting **which nodes in a business network will be affected**, **when**, and **how severely**, given an initial shock at any node. The framework combines Graph Convolutional Networks (GCN) to capture network structure with temporal models (LSTM and Transformer) to track how disruption evolves over time.

The key finding is that purely structural heuristics (degree centrality, PageRank) are near-useless for this task (AUC ≈ 0.49), while the GCN+LSTM model achieves **F1 = 0.67 and AUC = 0.91** — demonstrating that both graph topology and temporal dynamics are essential for accurate prediction.

---

## Motivation

Business networks are highly interconnected. A single high-degree node failure can affect 50%+ of the network within 5 time steps. Traditional risk models treat firms in isolation and miss these propagation effects entirely. Graph Neural Networks are a natural fit because:

- Companies and their dependencies form a directed weighted graph
- Risk is not a local property — it depends on a node's position in the network relative to the shock source
- Disruption unfolds over time, making temporal modeling necessary on top of structural features

---

## Repository Structure

```
├── business_network_schema.sql     Oracle SQL schema with sample data
└── README.md                       This file
```

---

## Database Schema

The file `business_network_schema.sql` is compatible with **Oracle Database 12c and above** and contains two tables, sample data, and the extraction queries used in the experiments.

### `company_nodes`

Stores entity-level attributes for each business node in the network. Each row represents a single company, supplier, or financial counterparty.

| Column | Type | Description |
|---|---|---|
| `company_id` | VARCHAR2(20) | Unique node identifier |
| `company_name` | VARCHAR2(200) | Company name |
| `sector_code` | VARCHAR2(10) | One of: MANUF, LOGIST, FINANC, RETAIL, ENERGY, PHARMA, TECH, CHEM |
| `firm_size` | NUMBER [0,1] | Normalized revenue proxy |
| `financial_score` | NUMBER [0,1] | Normalized financial health |
| `resilience_score` | NUMBER [0,1] | Historical recovery performance (NULL if unknown) |
| `active_since` | DATE | Date the company became active in the network |
| `active` | CHAR | Y / N |
| `data_quality_flag` | NUMBER | 0 = clean, 1 = flagged |

### `company_edges`

Stores directed dependency relationships between entities. Each row represents a single dependency arc from source to target.

| Column | Type | Description |
|---|---|---|
| `edge_id` | NUMBER | Auto-generated primary key |
| `source_company` | VARCHAR2(20) | Node that depends on the target |
| `target_company` | VARCHAR2(20) | Supplier / financial counterparty |
| `dependency_type` | VARCHAR2(20) | SUPPLY_CHAIN, FINANCIAL, or CONTRACTUAL |
| `dependency_weight` | NUMBER (0,1] | Strength of dependency |
| `contract_start_date` | DATE | Start of the relationship |
| `contract_end_date` | DATE | End of the relationship (NULL if ongoing) |
| `active` | CHAR | Y / N |

### Sample Data

The schema includes 10 sample node rows and 12 sample edge rows representing a small fictional business network across sectors (manufacturing, logistics, finance, retail, energy, pharma, tech, chemicals).

### Extraction Queries

Two queries are included at the bottom of the file, as referenced in the paper's methodology section:

- **Node feature extraction** — selects active, clean-flagged nodes with their financial, sector, and size attributes for graph construction
- **Edge extraction** — selects active directed edges above the noise threshold (dependency weight > 0.05)

---

## Cascade Simulation

A node `v` becomes affected at time step `t` if the normalized influence it receives from already-affected upstream nodes exceeds its resilience threshold:

```
sum_j [ W_norm[v,j] * affected[j, t-1] ]  >  resilience(v) * 0.20
```

where `W_norm[v,j] = W[v,j] / max(1, in_degree(v))`.

Disruption scenarios are simulated for T = 5 time steps starting from a single shock node, producing a binary label tensor indicating which nodes are affected at each step.

---

## Results

| Model | Precision | Recall | F1 | AUC |
|---|---|---|---|---|
| Degree Centrality | 0.00 | 0.00 | 0.00 | 0.49 |
| PageRank | 0.04 | 0.12 | 0.05 | 0.44 |
| Random Forest | 0.09 | 0.55 | 0.16 | 0.61 |
| GCN Only | 0.25 | 0.78 | 0.38 | **0.91** |
| GCN + LSTM | **0.96** | 0.52 | **0.67** | 0.90 |
| GCN + Transformer | 0.44 | 0.65 | 0.52 | 0.90 |

---

## Citation

If you use this work, please cite:

> Kourdi, Jilan. (2026). *Predicting Post-Event Cascading Effects in Business Networks Using Graph Neural Networks and Temporal Modeling.*

---

## License

MIT License — see `LICENSE` for details.
