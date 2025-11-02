;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Sistema experto Rico Rico - Generacion de menus personalizados
;; FLUJO:
;; Entrada -> Filtrado -> Construccion -> Validacion -> 
;; ValidacionProporciones -> Seleccion -> Explicacion -> Reporte
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule MAIN
  (export ?ALL))

;; Reemplazamos defglobals por un template contexto
(deftemplate contexto
  (slot pedido-id (type SYMBOL) (default ninguno))
  (slot temporada (type SYMBOL) (default none))
  (slot estilo (type SYMBOL) (default cualquiera))
  (slot comensales (type INTEGER) (default 0))
  (slot precio-min (type FLOAT) (default 0.0))
  (slot precio-max (type FLOAT) (default 0.0))
  (slot vino (type SYMBOL) (default indistinto))
  (slot vinos-por-plato (type SYMBOL) (default no))
  (slot bebida-general (type SYMBOL) (default indistinto))
  (multislot dietas)
  (multislot dietas-soft)
  (multislot restricciones)
  (multislot restricciones-soft)
  (slot tipo-evento (type SYMBOL) (default ninguno))
  (slot mostrar-explicacion (type SYMBOL) (default si))
  (slot platos-aceptados (type INTEGER) (default 0))
  (slot platos-descartados (type INTEGER) (default 0)))

;; Constantes de configuración (estas sí pueden ser globales)
(defglobal MAIN
  ?*max-menus-generados* = 2000)

(defclass solicitud (is-a USER)
  (slot id (type SYMBOL))
  (slot tipo-evento (allowed-symbols familiar congress corporate christening wedding communion))
  (slot temporada (allowed-symbols spring summer autumn winter))
  (slot estilo (type SYMBOL))
  (slot comensales (type INTEGER))
  (slot precio-min (type FLOAT))
  (slot precio-max (type FLOAT))
  (slot vino (allowed-symbols si no indistinto yes no))
  (slot vinos-por-plato (allowed-symbols si no yes no))
  (slot bebida-general (type SYMBOL) (default indistinto))
  (slot mostrar-explicacion (allowed-symbols si no yes no) (default si))
  (slot opciones-por-categoria (type INTEGER) (default 1))
  (multislot dietas-obligatorias (default (create$)))
  (multislot dietas-soft (default (create$)))
  (multislot restricciones-ingredientes (default (create$)))
  (multislot restricciones-ingredientes-soft (default (create$)))
  (slot estado (allowed-symbols pendiente atendida) (default pendiente)))

(deftemplate pedido-activo
  (slot id (type SYMBOL))
  (slot tipo-evento (type SYMBOL))
  (slot temporada (type SYMBOL))
  (slot estilo (type SYMBOL))
  (slot comensales (type INTEGER))
  (slot precio-min (type FLOAT))
  (slot precio-max (type FLOAT))
  (slot vino (type SYMBOL))
  (slot vinos-por-plato (type SYMBOL))
  (slot bebida-general (type SYMBOL))
  (slot mostrar-explicacion (type SYMBOL))
  (slot opciones-por-categoria (type INTEGER))
  (multislot dietas-obligatorias)
  (multislot dietas-soft)
  (multislot restricciones-ingredientes)
  (multislot restricciones-ingredientes-soft))

(defclass plato (is-a USER)
  (slot id (type SYMBOL))
  (slot nombre (type STRING))
  (slot tipo (allowed-symbols starter main_course dessert))
  (slot precio (type FLOAT))
  (slot categoria (type SYMBOL) (default desconocido))
  (multislot estilos (default (create$)))
  (multislot temporadas (default (create$)))
  (slot temperatura (type SYMBOL))
  (slot complejidad (allowed-symbols low medium high))
  (slot cal (type INTEGER) (default 0))
  (slot max-comensales (type INTEGER))
  (multislot sabores (default (create$)))
  (multislot dietas (default (create$)))
  (multislot ingredientes (default (create$)))
  (multislot bebidas (default (create$))))

(defclass bebida (is-a USER)
  (slot id (type SYMBOL))
  (slot nombre (type STRING))
  (slot alcohol (allowed-symbols si no))
  (slot precio (type FLOAT))
  (multislot estilos (default (create$)))
  (multislot flavour (default (create$)))
  (slot subtype (type SYMBOL)))

(deftemplate plato-candidato
  (slot instancia (type INSTANCE))
  (slot id (type SYMBOL))
  (slot nombre (type STRING))
  (slot tipo (type SYMBOL))
  (slot precio (type FLOAT))
  (slot categoria (type SYMBOL))
  (multislot estilos)
  (multislot temporadas)
  (slot complejidad (type SYMBOL))
  (slot temperatura (type SYMBOL))
  (slot cal (type INTEGER))
  (slot max-comensales (type INTEGER))
  (multislot sabores)
  (multislot dietas)
  (multislot ingredientes)
  (multislot bebidas))

(deftemplate menu-candidato
  (slot id (type SYMBOL))
  (slot precio (type FLOAT))
  (slot posicion (type FLOAT))
  (slot puntuacion (type FLOAT))
  (slot bebida (type SYMBOL))
  (slot bebida-nombre (type STRING))
  (multislot platos)
  (multislot detalles)
  (multislot costes))

(deftemplate seleccion-final
  (slot categoria (allowed-symbols economico medio premium))
  (slot opcion (type INTEGER) (default 1))
  (slot menu (type SYMBOL))
  (slot precio (type FLOAT))
  (slot puntuacion (type FLOAT)))

(deftemplate fase
  (slot etapa (type SYMBOL))
  (slot estado (type SYMBOL)))

(deftemplate pendiente-evaluar
  (slot plato-instancia (type INSTANCE)))

(deftemplate plato-evaluado
  (slot plato-instancia (type INSTANCE)))

(deftemplate titulo-mostrado
  (slot categoria (type SYMBOL)))

;; Templates para validaciones declarativas
(deftemplate validacion-proporcion
  (slot menu-id (type SYMBOL))
  (slot componente (type SYMBOL))
  (slot valida (type SYMBOL) (allowed-symbols si no)))

(deftemplate menu-validado
  (slot menu-id (type SYMBOL))
  (slot todas-proporciones-ok (type SYMBOL) (allowed-symbols si no)))

;; Template para propuestas de menú (antes de validación)
(deftemplate menu-propuesta
  (slot id (type SYMBOL))
  (slot starter (type SYMBOL))
  (slot main (type SYMBOL))
  (slot dessert (type SYMBOL))
  (slot estado (type SYMBOL) (default pendiente)))  ; pendiente, validando, rechazado, aceptado

;; Template para control de generación
(deftemplate control-generacion
  (slot generadas (type INTEGER) (default 0))
  (slot limite (type INTEGER) (default 500)))

;; Template para propuestas ya creadas (evitar duplicados)
(deftemplate propuesta-creada
  (slot starter (type SYMBOL))
  (slot main (type SYMBOL))
  (slot dessert (type SYMBOL)))

;; Template para validaciones específicas de un menú
(deftemplate validacion-menu
  (slot menu-id (type SYMBOL))
  (slot tipo (type SYMBOL))  ; temperatura, calorias, sabores, categorias, complejidad
  (slot resultado (type SYMBOL))  ; ok, fallo
  (slot razon (type STRING) (default "")))

;; Template para bebidas asignadas
(deftemplate bebida-asignada
  (slot menu-id (type SYMBOL))
  (slot bebida-id (type SYMBOL))
  (slot precio (type FLOAT))
  (slot nombre (type STRING)))

;; Template para explicaciones declarativas
(deftemplate explicacion
  (slot menu-id (type SYMBOL))
  (slot tipo (type SYMBOL))  ; estilo, temperatura, sabor, evento, dieta, etc
  (slot prioridad (type INTEGER) (default 5))
  (slot texto (type STRING)))

;; Templates para conocimiento declarativo
(deftemplate categoria-incompatible
  (slot cat1 (type SYMBOL))
  (slot cat2 (type SYMBOL)))

(deftemplate sabor-compatible
  (slot sabor1 (type SYMBOL))
  (slot sabor2 (type SYMBOL)))

(deftemplate vino-compatible
  (slot subtype (type SYMBOL))
  (slot sabor (type SYMBOL)))

(deftemplate vino-compatible-postre
  (slot subtype (type SYMBOL))
  (slot sabor (type SYMBOL)))

(deftemplate estilo-evento
  (slot evento (type SYMBOL))
  (slot estilo (type SYMBOL))
  (slot prioridad (type SYMBOL)))

(deftemplate complejidad-evento
  (slot evento (type SYMBOL))
  (slot complejidad (type SYMBOL)))
