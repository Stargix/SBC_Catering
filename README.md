# Rico Rico - Sistema Experto de Generación de Menús

## Descripción General
Rico Rico es un sistema experto basado en reglas en CLIPS que genera menús personalizados para eventos. Utiliza módulos especializados para validar restricciones dietéticas, compatibilidades gastronómicas y preferencias de bebidas.

Características principales:
- Generación automática de menús equilibrados
- Validación de restricciones dietéticas (obligatorias y opcionales)
- Compatibilidad de sabores y maridajes
- Selección automática de vinos
- Explicaciones sobre la validez de cada menú
- Tres categorías de precio: Económico, Medio y Premium

------------------------------------------------------------

## Estructura del repositorio
/home/stargix/Desktop/uni/SBC/Final/
│
├── run.sh              # Ejecución interactiva
├── test.sh             # Suite de pruebas automáticas
├── view_tests.sh       # Visualización de resultados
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

------------------------------------------------------------

## Uso

### Ejecución interactiva

```bash
clips -f2 run.clp
```

Carga los módulos y bases de datos, solicita información del evento en formato tipo chat usando el archivo solicitud.clp, y genera menús por categoría con explicación y desglose de precios.

Para depuración, se recomienda usar el archivo `run_debug.clp`, que utiliza una solicitud prediseñada y evita tener que introducir los datos manualmente.


### Ejecución de pruebas automáticas
./test.sh
Ejecuta cinco configuraciones predefinidas y genera resultados en test_results/.

Test  | Descripción
------|--------------
test1 | Wedding Summer, 50 invitados, €80-150, vegetariano (soft)
test2 | Corporate Winter, 100 invitados, €40-70, sin alcohol, gluten-free
test3 | Familiar Spring, 20 invitados, €25-45
test4 | Christening Autumn, 30 invitados, €35-55, vegan + no-oil
test5 | Congress Summer, 200 invitados, €50-80

------------------------------------------------------------

## Flujo del sistema
ENTRADA
↓
FILTRADO
↓
CONSTRUCCIÓN DE MENÚS
↓
VALIDACIÓN
↓
VALIDACIÓN DE PROPORCIONES
↓
SELECCIÓN
↓
EXPLICACIÓN
↓
REPORTE FINAL

Módulos:
- main.clp: Definiciones y templates base
- conocimiento.clp: Base de conocimiento y compatibilidades
- funciones.clp: Funciones auxiliares de filtrado y validación
- modulos.clp: Módulos de proceso y flujo de ejecución

------------------------------------------------------------

## Creación de nuevos tests
1. Crear tests/testN.clp con:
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

2. Añadir el test al array test_configs en test.sh

------------------------------------------------------------
