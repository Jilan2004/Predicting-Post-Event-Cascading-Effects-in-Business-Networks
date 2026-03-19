-- =============================================================================
-- Oracle SQL Schema: Cascading Effects Prediction Framework
-- Description : Relational database schema for business network data storage,
--               supporting the framework described in:
--               "Predicting Post-Event Cascading Effects in Business Networks
--                Using Graph Neural Networks and Temporal Modeling"
-- Compatibility: Oracle Database 12c and above
-- =============================================================================


-- -----------------------------------------------------------------------------
-- TABLE: company_nodes
-- Description: Stores entity-level attributes for each business node in the
--              network. Each row represents a single company, supplier, or
--              financial counterparty.
-- -----------------------------------------------------------------------------

CREATE TABLE company_nodes (
    company_id          VARCHAR2(20)    NOT NULL,
    company_name        VARCHAR2(200)   NOT NULL,
    sector_code         VARCHAR2(10)    NOT NULL,   -- e.g. MANUF, FINANC, RETAIL
    firm_size           NUMBER(10,2)    NOT NULL,   -- normalized [0,1]: revenue proxy
    financial_score     NUMBER(5,4)     NOT NULL,   -- normalized [0,1]: financial health
    resilience_score    NUMBER(5,4)     DEFAULT NULL, -- normalized [0,1]; NULL if unknown
    active_since        DATE            NOT NULL,
    active              CHAR(1)         DEFAULT 'Y' NOT NULL CHECK (active IN ('Y','N')),
    data_quality_flag   NUMBER(1)       DEFAULT 0   NOT NULL CHECK (data_quality_flag IN (0,1)),
    last_updated        DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_company_nodes PRIMARY KEY (company_id)
);

-- Index for common query filters
CREATE INDEX idx_nodes_sector   ON company_nodes (sector_code);
CREATE INDEX idx_nodes_active   ON company_nodes (active, data_quality_flag);


-- -----------------------------------------------------------------------------
-- TABLE: company_edges
-- Description: Stores directed dependency relationships between entities.
--              Each row represents a single dependency arc from source to target.
-- -----------------------------------------------------------------------------

CREATE TABLE company_edges (
    edge_id             NUMBER          GENERATED ALWAYS AS IDENTITY,
    source_company      VARCHAR2(20)    NOT NULL,
    target_company      VARCHAR2(20)    NOT NULL,
    dependency_type     VARCHAR2(20)    NOT NULL
                        CHECK (dependency_type IN ('SUPPLY_CHAIN','FINANCIAL','CONTRACTUAL')),
    dependency_weight   NUMBER(5,4)     NOT NULL
                        CHECK (dependency_weight > 0 AND dependency_weight <= 1),
    contract_start_date DATE            NOT NULL,
    contract_end_date   DATE            DEFAULT NULL,
    active              CHAR(1)         DEFAULT 'Y' NOT NULL CHECK (active IN ('Y','N')),
    last_updated        DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_company_edges  PRIMARY KEY (edge_id),
    CONSTRAINT fk_edge_source    FOREIGN KEY (source_company)
                                 REFERENCES company_nodes (company_id),
    CONSTRAINT fk_edge_target    FOREIGN KEY (target_company)
                                 REFERENCES company_nodes (company_id),
    CONSTRAINT uq_edge_pair      UNIQUE (source_company, target_company, dependency_type)
);

-- Index for graph traversal queries
CREATE INDEX idx_edges_source   ON company_edges (source_company, active);
CREATE INDEX idx_edges_target   ON company_edges (target_company, active);
CREATE INDEX idx_edges_weight   ON company_edges (dependency_weight);


-- =============================================================================
-- SAMPLE DATA: 10 representative nodes
-- =============================================================================

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C001','Alpha Manufacturing Ltd',   'MANUF',  0.82, 0.74, 0.61, DATE '2015-03-01', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C002','Beta Components GmbH',      'MANUF',  0.55, 0.58, 0.49, DATE '2017-06-15', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C003','Gamma Logistics SA',        'LOGIST', 0.43, 0.66, 0.53, DATE '2016-01-20', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C004','Delta Finance Corp',        'FINANC', 0.91, 0.81, 0.70, DATE '2012-09-10', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C005','Epsilon Retail Group',      'RETAIL', 0.38, 0.47, 0.42, DATE '2019-04-05', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C006','Zeta Energy PLC',           'ENERGY', 0.67, 0.62, 0.55, DATE '2014-11-30', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C007','Eta Pharmaceuticals Inc',   'PHARMA', 0.74, 0.79, 0.68, DATE '2013-07-22', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C008','Theta Tech Solutions',      'TECH',   0.61, 0.71, 0.60, DATE '2018-02-14', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C009','Iota Chemicals BV',         'CHEM',   0.50, 0.54, NULL,  DATE '2020-08-01', 'Y', 0);

INSERT INTO company_nodes
    (company_id, company_name, sector_code, firm_size, financial_score,
     resilience_score, active_since, active, data_quality_flag)
VALUES ('C010','Kappa Aerospace Ltd',       'MANUF',  0.88, 0.83, 0.73, DATE '2011-05-17', 'Y', 0);

COMMIT;


-- =============================================================================
-- SAMPLE DATA: 12 representative directed edges
-- =============================================================================

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C001','C003','SUPPLY_CHAIN', 0.78, DATE '2018-01-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C001','C004','FINANCIAL',   0.62, DATE '2019-06-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C002','C001','SUPPLY_CHAIN', 0.85, DATE '2017-03-15', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C002','C009','SUPPLY_CHAIN', 0.41, DATE '2020-09-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C003','C005','SUPPLY_CHAIN', 0.56, DATE '2019-01-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C004','C007','FINANCIAL',   0.33, DATE '2016-11-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C004','C010','FINANCIAL',   0.71, DATE '2015-04-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C006','C001','SUPPLY_CHAIN', 0.48, DATE '2018-07-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C007','C008','CONTRACTUAL', 0.29, DATE '2021-01-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C008','C005','CONTRACTUAL', 0.52, DATE '2020-03-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C009','C006','SUPPLY_CHAIN', 0.67, DATE '2020-10-01', 'Y');

INSERT INTO company_edges
    (source_company, target_company, dependency_type, dependency_weight,
     contract_start_date, active)
VALUES ('C010','C002','SUPPLY_CHAIN', 0.44, DATE '2019-09-15', 'Y');

COMMIT;


-- =============================================================================
-- EXTRACTION QUERIES (as referenced in the paper)
-- =============================================================================

-- Extract active node features for graph construction
SELECT company_id,
       financial_score,
       sector_code,
       firm_size,
       resilience_score,
       active_since
FROM   company_nodes
WHERE  active            = 'Y'
AND    data_quality_flag = 0;

-- Extract active directed edges above noise threshold
SELECT source_company,
       target_company,
       dependency_weight,
       dependency_type,
       contract_start_date
FROM   company_edges
WHERE  active            = 'Y'
AND    dependency_weight > 0.05;
