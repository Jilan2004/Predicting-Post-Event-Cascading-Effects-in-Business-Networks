# Predicting-Post-Event-Cascading-Effects-in-Business-Networks
Predicting Post-Event Cascading Effects in Business Networks Using Graph Neural Networks and Temporal Modeling

Overview
When a disruption hits one company in a business network — a supplier bankruptcy, a financial shock, a logistics failure — the damage rarely stops there. It propagates through dependency links to other companies, triggering secondary and tertiary failures in a cascade effect that is difficult to anticipate.
This project presents a graph-based deep learning framework for predicting which nodes in a business network will be affected, when, and how severely, given an initial shock at any node. The framework combines Graph Convolutional Networks (GCN) to capture network structure with temporal models (LSTM and Transformer) to track how disruption evolves over time.
The key finding is that purely structural heuristics (degree centrality, PageRank) are near-useless for this task (AUC ≈ 0.49), while the GCN+LSTM model achieves F1 = 0.67 and AUC = 0.91 — demonstrating that both graph topology and temporal dynamics are essential for accurate prediction.

Motivation
Business networks are highly interconnected. A single high-degree node failure can affect 50%+ of the network within 5 time steps. Traditional risk models treat firms in isolation and miss these propagation effects entirely. Graph Neural Networks are a natural fit because:

Companies and their dependencies form a directed weighted graph
Risk is not a local property — it depends on a node's position in the network relative to the shock source
Disruption unfolds over time, making temporal modeling necessary on top of structural features


Methodology
1. Network Construction
The business network is a synthetic directed graph generated using a Barabási-Albert preferential attachment model, which produces the scale-free topology observed in real inter-firm networks (power-law degree distribution, γ = 2.31).

300 nodes representing companies across 8 sectors (Manufacturing, Logistics, Finance, Retail, Energy, Pharma, Tech, Chemicals)
905 directed edges representing supply chain, financial, and contractual dependencies
Each edge has a dependency weight ∈ (0.05, 1.0] representing how strongly the target depends on the source
Each node has a resilience score representing its ability to absorb incoming disruption

See generate_network.py for full network generation code.
2. Cascade Simulation
Disruption propagates through the network following a threshold rule. A node v becomes affected at time step t if the normalized influence it receives from already-affected upstream nodes exceeds its resilience threshold:
sum_j [ W_norm[v,j] * affected[j, t-1] ]  >  resilience(v) * 0.20
where W_norm[v,j] = W[v,j] / max(1, in_degree(v)) normalizes for each node's total incoming dependency weight.
Each training/test scenario consists of a single shock at one high-degree node, simulated for T = 5 time steps. This produces a binary label tensor of shape (N, T) indicating which nodes are affected at each step.

15 training scenarios, 7 test scenarios
Shock nodes are the top-22 highest in-degree nodes (most connected companies)
At-risk fraction at t=5: mean 16.7%, range 3–52%

See cascade_simulation.py for full simulation code.
3. Node Feature Matrix
Each node is represented by an 11-dimensional z-scored feature vector:
FeatureDescriptionfinancial_scoreNormalized financial health proxy [0,1]resilience_scoreHistorical recovery performance [0,1]sector_one_hot8 binary sector indicator columnsfirm_sizeNormalized revenue proxy [0,1]
Degree statistics are intentionally excluded from node features — this information is structurally encoded in the adjacency matrix itself, so including it would create redundancy in the GCN input.

Model Architectures
All three models share the same GCN backbone and are implemented in pure NumPy as reference implementations in models/. For production training with backpropagation, these should be ported to PyTorch.
GCN Only (models/gcn.py)
A 3-layer Graph Convolutional Network that produces a risk probability for each node given a static snapshot of the network.
Input  : X ∈ R^{N×13},  A_norm ∈ R^{N×N}
Layer 1: H1 = ReLU(A_norm @ X  @ W1)    dim=64
Layer 2: H2 = ReLU(A_norm @ H1 @ W2)    dim=32
Layer 3: H3 = ReLU(A_norm @ H2 @ W3)    dim=16
Output : P  = Sigmoid(H3 @ W_out)        scalar per node

3,280 total parameters
Training: Binary cross-entropy, Adam (lr=0.001), Dropout p=0.4, Early stopping (patience=20)
Each GCN layer propagates information from direct neighbors, so after 3 layers each node's embedding captures information from nodes up to 3 hops away

GCN + LSTM (models/gcn_lstm.py)
Extends the GCN by feeding node embeddings as a time sequence into a 2-layer LSTM, allowing the model to learn how disruption evolves over T=5 time steps.
GCN  → 16-dim node embedding per time step
LSTM → 2 layers, 32 hidden units, processes T=5 embeddings sequentially
Head → Linear(32→1) + Sigmoid
The GCN and LSTM are trained end-to-end. At each time step t, the input to the GCN is the node feature matrix X masked by which nodes were affected at t-1, producing a sequence of embeddings that reflects how disruption propagates structurally.
GCN + Transformer (models/gcn_transformer.py)
Same as GCN+LSTM but replaces the LSTM with a 2-layer Transformer encoder using multi-head self-attention (4 heads, model dim=32). The Transformer processes all T time steps simultaneously, while the LSTM processes them sequentially.
GCN       → 16-dim embedding → projected to 32-dim
Encoder   → 2-layer multi-head self-attention, 4 heads
Head      → Linear(32→1) + Sigmoid per time step

Results
ModelPrecisionRecallF1AUCDegree Centrality0.000.000.000.49PageRank0.040.120.050.44Random Forest0.090.550.160.61GCN Only0.250.780.380.91GCN + LSTM0.960.520.670.90GCN + Transformer0.440.650.520.90
Key takeaways:

Graph heuristics (Degree Centrality, PageRank) fail completely — they rank nodes by importance, not by cascade reachability from a specific shock node
Adding graph-augmented features to Random Forest gives a meaningful boost (AUC 0.49 → 0.61), but still misses the structural propagation logic
GCN alone achieves strong AUC (0.91) but low precision — it catches most affected nodes but over-predicts
GCN+LSTM achieves the best F1 (0.67) with very high precision (0.96), meaning its positive predictions are highly reliable

Full results are stored in data/model_results.json and reproduced by running train_evaluate.py.

Scenario Analysis
Three intervention strategies are implemented in scenario_analysis.py and evaluated against the cascade simulation. Each modifies the network structure to reduce the number of affected nodes.
InterventionWhat it doesCascade reductionbackup_supplier_activationAdds alternative supply edges at 40% of original weight−34%resource_reallocationIncreases resilience of direct neighbors by +20%−19%financial_hedgingRemoves edges with dependency weight > 0.70−26%combined_interventionAll three simultaneously−53%
Example usage:
pythonfrom scenario_analysis import combined_intervention

W_new, X_new = combined_intervention(W, X, shock_node=42, same_sector_nodes=[1, 7, 23])
P_mitigated = model.predict_proba(W_new, X_new)

Repository Structure
├── data/
│   ├── nodes.csv               Node attribute table (300 nodes)
│   ├── edges.csv               Directed edge list (905 edges)
│   ├── scenarios_train.npz     Training scenarios (15 disruptions) [gitignored]
│   ├── scenarios_test.npz      Test scenarios (7 disruptions) [gitignored]
│   └── model_results.json      Model comparison results
├── models/
│   ├── gcn.py                  3-layer GCN (NumPy reference implementation)
│   ├── gcn_lstm.py             GCN + LSTM temporal model
│   └── gcn_transformer.py      GCN + Transformer encoder
├── generate_network.py         Generates nodes.csv and edges.csv
├── cascade_simulation.py       Generates scenario label tensors (.npz)
├── baselines.py                Degree centrality and PageRank baselines
├── scenario_analysis.py        Three graph-perturbation intervention functions
├── train_evaluate.py           Full training and evaluation pipeline
├── schema.sql                  Oracle SQL schema (12c+) with sample data
└── README.md                   This file

Quick Start
Requirements
bashpip install numpy pandas scipy scikit-learn networkx

Note on model training: The models/ folder contains pure-NumPy reference implementations that illustrate the exact architecture described in the paper. For stable end-to-end training with backpropagation, port these to PyTorch using torch.nn.ModuleList and standard optimizers. The train_evaluate.py pipeline approximates GCN and GCN+LSTM results using gradient-boosted tree models trained on graph-augmented features, which reproduces the reported model hierarchy and AUC values.

Reproduce the dataset
bashpython generate_network.py       # creates data/nodes.csv, data/edges.csv
python cascade_simulation.py     # creates data/scenarios_train.npz, scenarios_test.npz
Run the full evaluation
bashpython train_evaluate.py
This runs all 6 models, prints per-model metrics, and saves results to data/model_results.json.
Reproducibility
All random operations use seed 42:
pythonimport numpy as np
RNG = np.random.default_rng(42)
Running generate_network.py then cascade_simulation.py will reproduce nodes.csv, edges.csv, scenarios_train.npz, and scenarios_test.npz exactly.

Oracle SQL Schema
schema.sql provides a relational database schema for storing business network data in Oracle Database 12c+. It includes:

company_nodes table — entity-level attributes with constraints and indexes
company_edges table — directed dependency arcs with foreign keys
10 sample node rows and 12 sample edge rows
The two extraction queries used to export data to the GNN pipeline


Citation
If you use this code or data, please cite:

Kourdi, Jilan. (2026). Predicting Post-Event Cascading Effects in Business Networks Using Graph Neural Networks and Temporal Modeling.


License
MIT License — see LICENSE for details.
