# Rico Rico - Expert System for Menu Generation

## General Description
Rico Rico is a rule-based expert system in CLIPS that generates personalized menus for events. It uses specialized modules to validate dietary restrictions, gastronomic compatibilities, and beverage preferences.

Main features:
- Automatic generation of balanced menus
- Validation of dietary restrictions (mandatory and optional)
- Flavor compatibility and pairings
- Automatic wine selection
- Explanations about the validity of each menu
- Three price categories: Economic, Medium, and Premium

------------------------------------------------------------

## Estructura del repositorio
```
/SBC_Catering/
│
├── run.sh # Interactive execution
├── test.sh # Automated test suite
├── view_tests.sh # View results
│
├── modules/
│   ├── main.clp
│   ├── conocimiento.clp
│   ├── funciones.clp
│   └── modulos.clp
│
├── instances/
│   ├── catering_facts.clp
│   └── begudes_facts.clp
│
├── tests/
│   ├── test1.clp  ... test5.clp
│
└── test_results/
    ├── test1_output.txt
    ├── test2_output.txt
    └── ...
```

## Usage

### Interactive Execution
```bash
clips -f2 run.clp
```

Loads the modules and databases, requests event information in a chat-like format using the `solicitud.clp` file, and generates menus by category with explanation and price breakdown.

For debugging, it is recommended to use the `run_debug.clp` file, which uses a predefined request and avoids having to enter the data manually.

### Automated Test Execution
```bash
./test.sh
```

Ejecuta cinco configuraciones predefinidas y genera resultados en `test_results/`.

| Test  | Descripción |
|-------|-------------|
| test1 | Wedding Summer, 50 guests, €80-150, vegetarian (soft) |
| test2 | Corporate Winter, 100 guests, €40-70, no alcohol, gluten-free |
| test3 | Familiar Spring, 20 guests, €25-45 |
| test4 | Christening Autumn, 30 guests, €35-55, vegan + no-oil |
| test5 | Congress Summer, 200 guests, €50-80 |

## Flujo del sistema
```
INPUT
  ↓
FILTERING
  ↓
MENU CONSTRUCTION
  ↓
VALIDATION
  ↓
PROPORTION VALIDATION
  ↓
SELECTION
  ↓
EXPLANATION
  ↓
FINAL REPORT
```

**Módulos:**
- `main.clp`: Base definitions and templates
- `conocimiento.clp`: Knowledge base and compatibilities
- `funciones.clp`: Auxiliary functions for filtering and validation
- `modulos.clp`: Process modules and execution flow

------------------------------------------------------------

## Creating New Tests
1. Create tests/testN.clp with:
(deffunction cargar-solicitud ()
  (bind ?id testN-description)
  (make-instance ?id of solicitud
    (id ?id)
    (tipo-evento wedding)
    (temporada summer)
    (comensales 50)
    (precio-min 80.0)
    (precio-max 150.0)
    (vino si)
    (vinos-por-plato si)
    (dietas-obligatorias (create$))
    (dietas-soft (create$ vegetarian))
    (mostrar-explicacion si)
    (opciones-por-categoria 1)
    (estado pendiente)))

2. Add the test to the test_configs array in test.sh

------------------------------------------------------------
