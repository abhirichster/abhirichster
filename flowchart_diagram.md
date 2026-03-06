# Research Collaboration Flowchart

```mermaid
flowchart TB
    %% Legend
    subgraph Legend["Legend"]
        direction LR
        L1["🔵 Leader (Project Leader)"]
        L2["🟢 University of Calgary"]
        L3["🟡 NRC Saskatoon"]
        L4["🔴 Research Themes"]
    end

    %% Project Leader
    Leader["👑 Marcus Samuel<br/>Project Leader"]:::leader

    %% University of Calgary Subgraph
    subgraph UCalgary["University of Calgary"]
        direction TB
        
        subgraph BiologyGenomics["Biology & Genomics"]
            direction TB
            CRC["CRC Tier 1"]
            Muench["Muench"]
            Fitzpatrick["Fitzpatrick"]
            Lebenzon["Lebenzon"]
            Facchini["Facchini"]
        end
        
        subgraph EngineeringGenetics["Engineering & Genetics"]
            direction TB
            Ro["Ro"]
            Yeaman["Yeaman"]
            Alvarado["Alvarado"]
        end
    end

    %% NRC Saskatoon Subgraph
    subgraph N RCS["NRC Saskatoon"]
        direction TB
        Kagale["Kagale"]
    end

    %% Research Themes Subgraph
    subgraph Themes["Research Themes"]
        direction TB
        T1["T1: Phenotyping & Genomics"]
        T2["T2: Molecular Breeding & Metabolomics"]
        T3["T3: Sustainability & Climate"]
        T4["T4: Integration & Translation"]
    end

    %% Styling
    classDef leader fill:#cfe2ff,stroke:#084298,stroke-width:3px,font-weight:bold;
    classDef ucalgary fill:#d1e7dd,stroke:#0f5132,font-weight:500;
    classDef nrc fill:#fff3cd,stroke:#856404,font-weight:500;
    classDef theme fill:#f8d7da,stroke:#842029,font-weight:bold;

    %% Apply institution styling
    class CRC,Muench,Fitzpatrick,Lebenzon,Facchini,Ro,Yeaman,Alvarado ucalgary;
    class Kagale nrc;
    class T1,T2,T3,T4 theme;

    %% Connections from Leaders to Themes
    Leader --> T1
    Leader --> T3
    Leader --> T4

    %% Connections from Biology & Genomics to Themes
    CRC --> T1
    CRC --> T2
    Muench --> T1
    Fitzpatrick --> T1
    Lebenzon --> T1
    Facchini --> T2

    %% Connections from Engineering & Genetics to Themes
    Ro --> T2
    Ro --> T4
    Yeaman --> T2
    Alvarado --> T3
    Alvarado --> T4

    %% Connections from NRC to Themes
    Kagale --> T2
    Kagale --> T3
    Kagale --> T4

    %% Cross-institutional coordination link
    Leader -.->|Strategic Coordination| Kagale
```

## Color Coding Reference

| Element | Color | Description |
|---------|-------|-------------|
| **Leader** | Blue (#cfe2ff) | Project Leader - Marcus Samuel |
| **University of Calgary** | Green (#d1e7dd) | All UCalgary researchers |
| **NRC Saskatoon** | Yellow (#fff3cd) | NRC researcher - Kagale |
| **Research Themes** | Red/Pink (#f8d7da) | T1-T4 thematic areas |

## Collaboration Structure Summary

- **Project Leader**: Marcus Samuel (👑) - Coordinates across all themes and institutions
- **University of Calgary**: 
  - Biology & Genomics (CRC Tier 1, Muench, Fitzpatrick, Lebenzon, Facchini)
  - Engineering & Genetics (Ro, Yeaman, Alvarado)
- **NRC Saskatoon**: Kagale
- **Research Themes**:
  - T1: Phenotyping & Genomics
  - T2: Molecular Breeding & Metabolomics
  - T3: Sustainability & Climate
  - T4: Integration & Translation
