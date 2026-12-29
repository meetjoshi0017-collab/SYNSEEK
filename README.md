# SYNSEEK

Find the pre- and postsynaptic partners of your query neurons in the FAFB/FlyWire connectome.

SYNSEEK is an R script 
SYNSEEK checks whether your query neurons are synaptic partners of another set of neurons. 
You supply the connection tables (inputs and outputs) for that second set, and SYNSEEK searches the From and To columns for your query neurons' body IDs:

If a query neuron appears in the From column, it sends signals to that neuron, so it is presynaptic (upstream).
If a query neuron appears in the To column, it receives signals from that neuron, so it is postsynaptic (downstream).

The results of the code list every match, with synapse counts and predicted neurotransmitters.

> This code was written as part of my project and also had a lot of help from Claude.

---

## What it does

Given:

1. a list of query neurons (e.g. your clock neurons), and
2. one or more connection tables (e.g. the inputs/outputs of another neuron set, downloaded from Codex),

SYNSEEK checks every connection in each table and reports where a query neuron is involved:

| Case | Query neuron is in... | Partner role                            | Direction label   |
|------|---------------------- |-----------------------------------------|-------------------|
| A    | `From` column         | **Downstream** (query sends to partner) | `Query → Partner` |
| B    | `To` column           | **Upstream** (partner sends to query)   | `Partner → Query` |

It then writes an Excel file with the full connection table and a per-neuron summary.

---

## Requirements

- R (4.0 or later recommended)
- Packages (installed automatically on first run): `readxl`, `dplyr`, `writexl`

---

## Input format

A single Excel file (`.xlsx`) with multiple sheets.

### Sheet 1: query neurons
For example

| name | body_id            | hemisphere |
|------|--------------------|------------|
| LNv  | 720575940628360506 | R          |
| ...  | ...                | ...        |

- Exactly three columns, in this order: `name`, `body_id`, `hemisphere`
- Column headers are renamed by position, so the order matters more than the exact header text.


### Sheets 2 and onwards: connection tables

One sheet per connection table, with five columns in this order:

| From         | To           | Neuropil | Synapses | NeuroTransmitter |
|--------------|--------------|----------|----------|------------------|
| 720575940... | 720575940... | LO_R     | 12       | ACH              |

- These sheets can be downloaded from FlyWire. Search your neuron type in the FAFB codex. Then select one the neurons, in case there are multiple. 
- Once you open the tab for specific neuron, scroll down to a box which says "Top connections with 5+ synapses". click on the link which says "CSV". 
- Paste this sheet in the codesheet which would go for the analysis. 
- `From` / `To`: FlyWire root IDs (presynaptic → postsynaptic)
- `Synapses`: number of synapses (numeric)
- Sheet names are kept and reported as `source_sheet` in the output, so name them same as your neuron type Eg. I downloaded the connection table of oviIN-R so I named the sheet oviIN-R.

### Important: 18-digit FlyWire IDs

Excel rounds numbers longer than 15 digits, which corrupts FlyWire IDs and causes **no matches**. To avoid this:

- Format the ID columns as Text before pasting IDs, or
- Prefix each ID with an apostrophe: `'720575940628360506` (the apostrophe is invisible in Excel).

If SYNSEEK finds no matches, this is the most likely cause.

---

## How to run

1. Open `partner_search_tool.R` in RStudio.
2. Run the whole script (`Ctrl/Cmd + Shift + Enter`).
3. When prompted, select your Excel file.
4. Results print to the console, open in the viewer, and are saved next to your input file.

---

## Output

A file called `synaptic_partners_output.xlsx`, saved in the same folder as your input, with two sheets:

**All Partners**: one row per connection involving a query neuron

| Column              | Description                            |
|---------------------|----------------------------------------|
| `name`              | Query neuron name                      |
| `body_id`           | Query neuron ID                        |
| `hemisphere`        | Query neuron hemisphere                |
| `source_sheet`      | Sheet the connection came from         |
| `partner_id`        | ID of the partner neuron               |
| `partner_role`      | `Upstream` or `Downstream`             |
| `direction`         | `Query → Partner` or `Partner → Query` |
| `Neuropil`          | Neuropil where the connection occurs   |
| `Synapses`          | Synapse count                          |
| `NeuroTransmitter`  | Predicted neurotransmitter             |

Summary: per query neuron, per sheet, per direction

| Column              | Description                             |
|---------------------|-----------------------------------------|
| `n_unique_partners` | Number of distinct partner neurons      |
| `total_synapses`    | Total synapses across those connections |
| `max_synapses`      | Strongest single connection             |
| `top_NT`            | Most common predicted neurotransmitter  |

---

## Tips and limitations

- Matching is on exact ID strings, so make sure query and connection IDs come from the same FlyWire materialization/version. Root IDs change when neurons are proofread.
- Neurotransmitter identities are computational predictions, so treat them as such.
- Rows are sorted by neuron, sheet, role, then synapse count (strongest first).

---

## Citing the data

If you use this tool with FAFB/FlyWire data, please cite the underlying resources:

- Dorkenwald, S. et al. (2024). Neuronal wiring diagram of an adult brain. Nature.
- Zheng, Z. et al. (2018). A complete electron microscopy volume of the brain of adult Drosophila melanogaster. Cell.
- Data accessed via [Codex](https://codex.flywire.ai).

---

## Author

Meet Joshi ([@meetjoshi0017-collab](https://github.com/meetjoshi0017-collab))
