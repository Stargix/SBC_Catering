;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo Entrada
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule Entrada
  (import MAIN ?ALL)
  (export ?ALL))

(defrule Entrada::cargar-pedido
  (object (is-a solicitud) (name ?inst)
          (id ?id)
          (tipo-evento ?tipo)
          (temporada ?temporada)
          (estilo ?estilo)
          (comensales ?comensales)
          (precio-min ?min)
          (precio-max ?max)
          (vino ?vino)
          (vinos-por-plato ?vpp)
          (bebida-general ?b)
          (mostrar-explicacion ?exp)
          (opciones-por-categoria ?opciones)
          (dietas-obligatorias $?dietas)
          (dietas-soft $?dietas-soft)
          (restricciones-ingredientes $?restr)
          (restricciones-ingredientes-soft $?restr-soft)
          (estado pendiente))
  =>
  (send ?inst put-estado atendida)
  
  ;; Normalizar valores yes/no a si/no (compatibilidad inglés/español)
  (bind ?vino-norm (if (eq ?vino yes) then si else (if (eq ?vino no) then no else ?vino)))
  (bind ?vpp-norm (if (eq ?vpp yes) then si else (if (eq ?vpp no) then no else ?vpp)))
  (bind ?exp-norm (if (eq ?exp yes) then si else (if (eq ?exp no) then no else ?exp)))
  
  ;; Crear hecho contexto en lugar de usar defglobals
  (assert (contexto
            (pedido-id ?id)
            (tipo-evento ?tipo)
            (temporada ?temporada)
            (estilo ?estilo)
            (comensales ?comensales)
            (precio-min ?min)
            (precio-max ?max)
            (vino ?vino-norm)
            (vinos-por-plato ?vpp-norm)
            (bebida-general ?b)
            (mostrar-explicacion ?exp-norm)
            (dietas $?dietas)
            (dietas-soft $?dietas-soft)
            (restricciones $?restr)
            (restricciones-soft $?restr-soft)
            (platos-aceptados 0)
            (platos-descartados 0)))
  
  (assert (pedido-activo
            (id ?id)
            (tipo-evento ?tipo)
            (temporada ?temporada)
            (estilo ?estilo)
            (comensales ?comensales)
            (precio-min ?min)
            (precio-max ?max)
            (vino ?vino-norm)
            (vinos-por-plato ?vpp-norm)
            (bebida-general ?b)
            (mostrar-explicacion ?exp-norm)
            (opciones-por-categoria ?opciones)
            (dietas-obligatorias $?dietas)
            (dietas-soft $?dietas-soft)
            (restricciones-ingredientes $?restr)
            (restricciones-ingredientes-soft $?restr-soft)))
  
  (printout t "[Input] Active request: " ?id " (" ?tipo " - " ?temporada ")" crlf)
  (assert (fase (etapa filtrar-platos) (estado pendiente))))

(defrule Entrada::enviar-a-filtrado
  ?fase <- (fase (etapa filtrar-platos) (estado pendiente))
  =>
  (retract ?fase)
  (assert (fase (etapa filtrar-platos) (estado en-progreso)))
  (focus Filtrado))


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo Filtrado
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule Filtrado
  (import MAIN ?ALL)
  (export ?ALL))

;; Evaluar platos directamente sin cola intermedia
(defrule Filtrado::evaluar-plato
  (fase (etapa filtrar-platos) (estado en-progreso))
  ?ctx <- (contexto (temporada ?temporada) (comensales ?n) 
                    (dietas $?dietas-req) (restricciones $?restr)
                    (tipo-evento ?tipo-evento) (precio-max ?precio-max)
                    (platos-aceptados ?aceptados) (platos-descartados ?descartados))
  (object (is-a plato) (name ?inst)
    (id ?id)
    (nombre ?nombre)
    (tipo ?tipo)
    (precio ?precio)
    (categoria ?categoria)
    (estilos $?estilos)
    (temporadas $?temporadas)
    (temperatura ?temperatura)
    (complejidad ?complejidad)
    (cal ?cal)
    (max-comensales ?max)
    (sabores $?sabores)
    (dietas $?dietas)
    (ingredientes $?ingredientes)
    (bebidas $?bebidas))
  (not (plato-evaluado (plato-instancia ?inst)))
  =>
  ;; Validaciones básicas
  (bind ?temporada-ok (temporada-disponible $?temporadas ?temporada))
  (bind ?capacidad-ok (<= ?n ?max))
  (bind ?dietas-ok (incluye-todos $?dietas-req $?dietas))
  (bind ?restricciones-ok (not (contiene-algun $?restr $?ingredientes)))
  
  ;; Validación: Estilo según tipo de evento
  (bind ?estilo-ok (validar-estilo-evento $?estilos ?tipo-evento))
  
  ;; Validación: Complejidad según tipo de evento
  (bind ?complejidad-ok (validar-complejidad-evento ?complejidad ?tipo-evento ?precio-max))

  (if (and ?temporada-ok ?capacidad-ok ?dietas-ok ?restricciones-ok 
           ?estilo-ok ?complejidad-ok)
    then
      (assert (plato-candidato
                (instancia ?inst)
                (id ?id)
                (nombre ?nombre)
                (tipo ?tipo)
                (precio ?precio)
                (categoria ?categoria)
                (estilos $?estilos)
                (temporadas $?temporadas)
                (complejidad ?complejidad)
                (temperatura ?temperatura)
                (cal ?cal)
                (max-comensales ?max)
                (sabores $?sabores)
                (dietas $?dietas)
                (ingredientes $?ingredientes)
                (bebidas $?bebidas)))
      (modify ?ctx (platos-aceptados (+ ?aceptados 1)))
    else
      (modify ?ctx (platos-descartados (+ ?descartados 1))))
  (assert (plato-evaluado (plato-instancia ?inst))))

(defrule Filtrado::finalizar
  (declare (salience -10))
  ?fase <- (fase (etapa filtrar-platos) (estado en-progreso))
  (contexto (platos-aceptados ?aceptados) (platos-descartados ?descartados))
  =>
  (printout t "[Filtering] Accepted: " ?aceptados " | Discarded: " ?descartados crlf)
  (retract ?fase)
  (assert (fase (etapa filtrar-platos) (estado finalizado)))
  (assert (fase (etapa generar-menues) (estado pendiente)))
  (focus Construccion))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo Construccion
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule Construccion
  (import MAIN ?ALL)
  (export ?ALL))

(defrule Construccion::activar
  ?fase <- (fase (etapa generar-menues) (estado pendiente))
  (contexto (precio-min ?min) (precio-max ?max))
  =>
  (retract ?fase)
  (assert (fase (etapa generar-menues) (estado en-progreso)))
  (printout t "[Construction] Generating menus with limit " ?*max-menus-generados* "..." crlf)
  
  ;; Generar propuestas usando enfoque híbrido controlado
  (bind ?starters (find-all-facts ((?p plato-candidato)) (eq ?p:tipo starter)))
  (bind ?mains (find-all-facts ((?p plato-candidato)) (eq ?p:tipo main_course)))
  (bind ?desserts (find-all-facts ((?p plato-candidato)) (eq ?p:tipo dessert)))
  
  (printout t "[Construction] Candidates: " (length$ ?starters) " starters, " 
            (length$ ?mains) " mains, " (length$ ?desserts) " desserts" crlf)
  
  (bind ?generadas 0)
  (bind ?intentos 0)
  (bind ?max-intentos (* ?*max-menus-generados* 5))  ; Máximo 2500 intentos
  
  ;; Generar hasta alcanzar el límite
  (while (and (< ?generadas ?*max-menus-generados*) (< ?intentos ?max-intentos))
    (bind ?intentos (+ ?intentos 1))
    
    ;; Seleccionar platos aleatorios
    (bind ?idx-s (random 1 (length$ ?starters)))
    (bind ?idx-m (random 1 (length$ ?mains)))
    (bind ?idx-d (random 1 (length$ ?desserts)))
    
    (bind ?s-fact (nth$ ?idx-s ?starters))
    (bind ?m-fact (nth$ ?idx-m ?mains))
    (bind ?d-fact (nth$ ?idx-d ?desserts))
    
    (bind ?s (fact-slot-value ?s-fact id))
    (bind ?m (fact-slot-value ?m-fact id))
    (bind ?d (fact-slot-value ?d-fact id))
    (bind ?ps (fact-slot-value ?s-fact precio))
    (bind ?pm (fact-slot-value ?m-fact precio))
    (bind ?pd (fact-slot-value ?d-fact precio))
    
    ;; Verificar si ya existe esta combinación
    (bind ?existe (any-factp ((?pc propuesta-creada))
                     (and (eq ?pc:starter ?s)
                          (eq ?pc:main ?m)
                          (eq ?pc:dessert ?d))))
    
    (if (not ?existe) then
      ;; Validar precio
      (bind ?precio-comida (+ ?ps ?pm ?pd))
      (if (and (>= ?precio-comida (* ?min 0.7))
               (<= ?precio-comida (* ?max 0.95)))
        then
          (bind ?id (gensym*))
          (assert (menu-propuesta
                    (id ?id)
                    (starter ?s)
                    (main ?m)
                    (dessert ?d)
                    (estado pendiente)))
          (assert (propuesta-creada (starter ?s) (main ?m) (dessert ?d)))
          (bind ?generadas (+ ?generadas 1)))))
  
  (printout t "[Construction] Completed: " ?generadas " proposals generated (" ?intentos " attempts)." crlf)
  (assert (fase (etapa generar-menues) (estado finalizado)))
  (focus Validacion))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo Validacion
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule Validacion
  (import MAIN ?ALL)
  (export ?ALL))

(defrule Validacion::activar
  ?fase <- (fase (etapa generar-menues) (estado finalizado))
  =>
  (retract ?fase)
  (assert (fase (etapa validar-propuestas) (estado en-progreso)))
  (printout t "[Validation] Starting declarative validation..." crlf))

;; ========================================
;; VALIDACIONES DECLARATIVAS INDIVIDUALES
;; ========================================

;; Validación: Temperatura del starter según temporada
(defrule Validacion::validar-temperatura-starter
  (declare (salience 100))
  (fase (etapa validar-propuestas) (estado en-progreso))
  (menu-propuesta (id ?id) (starter ?s) (estado pendiente))
  (plato-candidato (id ?s) (temperatura ?temp))
  (contexto (temporada ?temporada&~none&~all))
  (not (validacion-menu (menu-id ?id) (tipo temperatura)))
  =>
  (bind ?valido 
    (if (eq ?temporada summer)
      then (or (eq ?temp warm) (eq ?temp cold))
      else (if (eq ?temporada winter)
              then (eq ?temp hot)
              else TRUE)))
  
  (if ?valido
    then (assert (validacion-menu (menu-id ?id) (tipo temperatura) (resultado ok)))
    else (assert (validacion-menu (menu-id ?id) (tipo temperatura) (resultado fallo)
                        (razon "Temperatura inadecuada para la temporada")))))

;; Validación: Compatibilidad de sabores entre starter y main
(defrule Validacion::validar-sabores-compatibles
  (declare (salience 90))
  (fase (etapa validar-propuestas) (estado en-progreso))
  (menu-propuesta (id ?id) (starter ?s) (main ?m) (estado pendiente))
  (plato-candidato (id ?s) (sabores $?sab1))
  (plato-candidato (id ?m) (sabores $?sab2))
  (not (validacion-menu (menu-id ?id) (tipo sabores)))
  =>
  (bind ?compatible (validar-compatibilidad-sabores $?sab1 $?sab2))
  
  (if ?compatible
    then (assert (validacion-menu (menu-id ?id) (tipo sabores) (resultado ok)))
    else (assert (validacion-menu (menu-id ?id) (tipo sabores) (resultado fallo)
                        (razon "Sabores incompatibles entre starter y main")))))

;; Validación: Postre tras plato graso
(defrule Validacion::validar-postre-tras-graso
  (declare (salience 85))
  (fase (etapa validar-propuestas) (estado en-progreso))
  (menu-propuesta (id ?id) (main ?m) (dessert ?d) (estado pendiente))
  (plato-candidato (id ?m) (sabores $?sab-main))
  (plato-candidato (id ?d) (categoria ?cat-dessert) (sabores $?sab-dessert))
  (not (validacion-menu (menu-id ?id) (tipo postre-graso)))
  =>
  (bind ?valido (validar-postre-tras-graso $?sab-main ?cat-dessert $?sab-dessert))
  
  (if ?valido
    then (assert (validacion-menu (menu-id ?id) (tipo postre-graso) (resultado ok)))
    else (assert (validacion-menu (menu-id ?id) (tipo postre-graso) (resultado fallo)
                        (razon "Postre inadecuado tras plato graso")))))

;; Validación: Categorías incompatibles
(defrule Validacion::validar-categorias-incompatibles
  (declare (salience 80))
  (fase (etapa validar-propuestas) (estado en-progreso))
  (menu-propuesta (id ?id) (starter ?s) (main ?m) (dessert ?d) (estado pendiente))
  (plato-candidato (id ?s) (categoria ?cat1))
  (plato-candidato (id ?m) (categoria ?cat2))
  (plato-candidato (id ?d) (categoria ?cat3))
  (not (validacion-menu (menu-id ?id) (tipo categorias)))
  =>
  (bind ?valido (and (not (categorias-incompatibles ?cat1 ?cat2))
                     (not (categorias-incompatibles ?cat2 ?cat3))
                     (not (categorias-incompatibles ?cat1 ?cat3))))
  
  (if ?valido
    then (assert (validacion-menu (menu-id ?id) (tipo categorias) (resultado ok)))
    else (assert (validacion-menu (menu-id ?id) (tipo categorias) (resultado fallo)
                        (razon "Categorías incompatibles entre platos")))))

;; Validación: Calorías según temporada
(defrule Validacion::validar-calorias-temporada
  (declare (salience 75))
  (fase (etapa validar-propuestas) (estado en-progreso))
  (menu-propuesta (id ?id) (starter ?s) (main ?m) (dessert ?d) (estado pendiente))
  (plato-candidato (id ?s) (cal ?cal1))
  (plato-candidato (id ?m) (cal ?cal2))
  (plato-candidato (id ?d) (cal ?cal3))
  (contexto (temporada ?temporada&~none&~all))
  (not (validacion-menu (menu-id ?id) (tipo calorias)))
  =>
  (bind ?cal-total (+ ?cal1 ?cal2 ?cal3))
  (bind ?valido (validar-calorias-menu ?cal-total ?temporada))
  
  (if ?valido
    then (assert (validacion-menu (menu-id ?id) (tipo calorias) (resultado ok)))
    else (assert (validacion-menu (menu-id ?id) (tipo calorias) (resultado fallo)
                        (razon "Calorías inadecuadas para la temporada")))))

;; Validación: Complejidad para wedding con presupuesto bajo
(defrule Validacion::validar-complejidad-wedding
  (declare (salience 70))
  (fase (etapa validar-propuestas) (estado en-progreso))
  (menu-propuesta (id ?id) (main ?m) (estado pendiente))
  (plato-candidato (id ?m) (complejidad high))
  (contexto (tipo-evento wedding) (precio-max ?max&:(< ?max 30)))
  (not (validacion-menu (menu-id ?id) (tipo complejidad-wedding)))
  =>
  (assert (validacion-menu (menu-id ?id) (tipo complejidad-wedding) (resultado fallo)
                  (razon "Complejidad alta inapropiada para wedding con presupuesto bajo"))))

;; Marcar como validado si todas las validaciones son OK
(defrule Validacion::marcar-propuesta-valida
  (declare (salience -5))
  (fase (etapa validar-propuestas) (estado en-progreso))
  ?prop <- (menu-propuesta (id ?id) (estado pendiente))
  (not (validacion-menu (menu-id ?id) (resultado fallo)))
  =>
  (modify ?prop (estado validado)))

;; Rechazar propuesta si hay alguna validación fallida
(defrule Validacion::rechazar-propuesta-invalida
  (declare (salience -5))
  (fase (etapa validar-propuestas) (estado en-progreso))
  ?prop <- (menu-propuesta (id ?id) (estado pendiente))
  (validacion-menu (menu-id ?id) (resultado fallo))
  =>
  (modify ?prop (estado rechazado))
  (retract ?prop))  ; Eliminar propuestas rechazadas

;; ========================================
;; ASIGNACIÓN DE BEBIDAS (Declarativo)
;; ========================================

;; Asignar bebida a propuestas validadas
(defrule Validacion::asignar-bebida
  (declare (salience -10))
  (fase (etapa validar-propuestas) (estado en-progreso))
  (menu-propuesta (id ?id) (starter ?s) (main ?m) (dessert ?d) (estado validado))
  (plato-candidato (id ?s) (bebidas $?beb1) (sabores $?sab1))
  (plato-candidato (id ?m) (bebidas $?beb2) (sabores $?sab2))
  (plato-candidato (id ?d) (bebidas $?beb3) (sabores $?sab3))
  (not (bebida-asignada (menu-id ?id)))
  (contexto (vino ?vino) (vinos-por-plato ?vpp) (bebida-general ?bg))
  =>
  ;; Usar la función existente para seleccionar bebida
  (bind ?resultado (seleccionar-bebidas-menu $?beb1 $?beb2 $?beb3
                                             $?sab1 $?sab2 $?sab3
                                             ?vino ?vpp ?bg))
  (if (neq ?resultado FALSE)
    then
      (bind ?bebida-id (nth$ 1 ?resultado))
      (bind ?precio-beb (nth$ 2 ?resultado))
      (bind ?nombre-beb (nth$ 3 ?resultado))
      (assert (bebida-asignada
                (menu-id ?id)
                (bebida-id ?bebida-id)
                (precio ?precio-beb)
                (nombre ?nombre-beb)))))

;; ========================================
;; CREACIÓN DE MENÚS CANDIDATOS FINALES
;; ========================================

;; Crear menu-candidato a partir de propuesta validada con bebida
(defrule Validacion::crear-menu-candidato-final
  (declare (salience -15))
  (fase (etapa validar-propuestas) (estado en-progreso))
  ?prop <- (menu-propuesta (id ?id) (starter ?s) (main ?m) (dessert ?d) (estado validado))
  (bebida-asignada (menu-id ?id) (bebida-id ?bebida) (precio ?pb) (nombre ?nb))
  (plato-candidato (id ?s) (nombre ?n1) (precio ?p1))
  (plato-candidato (id ?m) (nombre ?n2) (precio ?p2))
  (plato-candidato (id ?d) (nombre ?n3) (precio ?p3))
  (contexto (precio-min ?min) (precio-max ?max))
  (not (menu-candidato (platos ?s ?m ?d)))  ; Evitar duplicados
  =>
  (bind ?precio-total (+ ?p1 ?p2 ?p3 ?pb))
  
  ;; Validar que el precio total esté en rango
  (if (and (>= ?precio-total ?min) (<= ?precio-total ?max))
    then
      (bind ?rango (- ?max ?min))
      (if (<= ?rango 0) then (bind ?rango 1.0))
      (bind ?pos (/ (- ?precio-total ?min) ?rango))
      (bind ?categoria (clasificar-categoria ?pos))
      (bind ?score (puntuacion-categoria ?pos ?categoria))
      
      (assert (menu-candidato
                (id ?id)
                (precio ?precio-total)
                (posicion ?pos)
                (puntuacion ?score)
                (bebida ?bebida)
                (bebida-nombre ?nb)
                (platos (create$ ?s ?m ?d))
                (detalles (create$ ?n1 ?n2 ?n3))
                (costes (create$ ?p1 ?p2 ?p3 ?pb)))))
  
  ;; Limpiar propuesta ya procesada
  (retract ?prop))

;; Finalizar validación
(defrule Validacion::finalizar-validacion
  (declare (salience -20))
  ?fase <- (fase (etapa validar-propuestas) (estado en-progreso))
  (not (menu-propuesta (estado pendiente)))
  (not (menu-propuesta (estado validado)))
  =>
  (bind ?total (length$ (find-all-facts ((?m menu-candidato)) TRUE)))
  (printout t "[Validation] " ?total " valid menus created." crlf)
  (retract ?fase)
  (assert (fase (etapa validar-propuestas) (estado finalizado)))
  (focus ValidacionProporciones))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo ValidacionProporciones
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule ValidacionProporciones
  (import MAIN ?ALL)
  (export ?ALL))

(defrule ValidacionProporciones::activar
  ?fase <- (fase (etapa validar-propuestas) (estado finalizado))
  =>
  (retract ?fase)
  (assert (fase (etapa validar-proporciones) (estado en-progreso))))

(defrule ValidacionProporciones::validar-proporcion-starter
  (declare (salience 10))
  (fase (etapa validar-proporciones) (estado en-progreso))
  (menu-candidato (id ?id) (costes $?costes) (precio ?precio-total) (posicion ?pos))
  (not (validacion-proporcion (menu-id ?id) (componente starter)))
  =>
  (bind ?p1 (nth$ 1 $?costes))
  (bind ?p2 (nth$ 2 $?costes))
  (bind ?p3 (nth$ 3 $?costes))
  (bind ?total-food (+ ?p1 ?p2 ?p3))
  (bind ?percent (/ ?p1 ?total-food))
  (bind ?categoria (clasificar-categoria ?pos))
  
  ;; Rangos por categoría con tolerancia muy flexible (soft constraint)
  (bind ?targets
    (switch ?categoria
      (case economico then (create$ 0.10 0.30))
      (case medio then (create$ 0.15 0.30))
      (case premium then (create$ 0.12 0.25))
      (default (create$ 0.10 0.30))))
  
  ;; Tolerancia amplia: ±25% para priorizar precio sobre proporciones
  (bind ?min (- (nth$ 1 ?targets) 0.25))
  (bind ?max (+ (nth$ 2 ?targets) 0.25))
  
  (bind ?valida (if (and (>= ?percent ?min) (<= ?percent ?max)) then si else no))
  (assert (validacion-proporcion (menu-id ?id) (componente starter) (valida ?valida))))

(defrule ValidacionProporciones::validar-proporcion-main
  (declare (salience 10))
  (fase (etapa validar-proporciones) (estado en-progreso))
  (menu-candidato (id ?id) (costes $?costes) (precio ?precio-total) (posicion ?pos))
  (not (validacion-proporcion (menu-id ?id) (componente main)))
  =>
  (bind ?p1 (nth$ 1 $?costes))
  (bind ?p2 (nth$ 2 $?costes))
  (bind ?p3 (nth$ 3 $?costes))
  (bind ?total-food (+ ?p1 ?p2 ?p3))
  (bind ?percent (/ ?p2 ?total-food))
  (bind ?categoria (clasificar-categoria ?pos))
  
  (bind ?targets
    (switch ?categoria
      (case economico then (create$ 0.30 0.50))
      (case medio then (create$ 0.35 0.50))
      (case premium then (create$ 0.35 0.50))
      (default (create$ 0.30 0.50))))
  
  ;; Tolerancia amplia: ±25% para priorizar precio sobre proporciones
  (bind ?min (- (nth$ 1 ?targets) 0.25))
  (bind ?max (+ (nth$ 2 ?targets) 0.25))
  
  (bind ?valida (if (and (>= ?percent ?min) (<= ?percent ?max)) then si else no))
  (assert (validacion-proporcion (menu-id ?id) (componente main) (valida ?valida))))

(defrule ValidacionProporciones::validar-proporcion-dessert
  (declare (salience 10))
  (fase (etapa validar-proporciones) (estado en-progreso))
  (menu-candidato (id ?id) (costes $?costes) (precio ?precio-total) (posicion ?pos))
  (not (validacion-proporcion (menu-id ?id) (componente dessert)))
  =>
  (bind ?p1 (nth$ 1 $?costes))
  (bind ?p2 (nth$ 2 $?costes))
  (bind ?p3 (nth$ 3 $?costes))
  (bind ?total-food (+ ?p1 ?p2 ?p3))
  (bind ?percent (/ ?p3 ?total-food))
  (bind ?categoria (clasificar-categoria ?pos))
  
  (bind ?targets
    (switch ?categoria
      (case economico then (create$ 0.08 0.25))
      (case medio then (create$ 0.12 0.25))
      (case premium then (create$ 0.12 0.25))
      (default (create$ 0.08 0.25))))
  
  ;; Tolerancia amplia: ±25% para priorizar precio sobre proporciones
  (bind ?min (- (nth$ 1 ?targets) 0.25))
  (bind ?max (+ (nth$ 2 ?targets) 0.25))
  
  (bind ?valida (if (and (>= ?percent ?min) (<= ?percent ?max)) then si else no))
  (assert (validacion-proporcion (menu-id ?id) (componente dessert) (valida ?valida))))

(defrule ValidacionProporciones::validar-proporcion-drink
  (declare (salience 10))
  (fase (etapa validar-proporciones) (estado en-progreso))
  (menu-candidato (id ?id) (costes $?costes) (precio ?precio-total))
  (not (validacion-proporcion (menu-id ?id) (componente drink)))
  =>
  (bind ?pb (nth$ 4 $?costes))
  (bind ?percent (/ ?pb ?precio-total))
  
  ;; Bebida debe ser entre 2% y 40% (muy flexible, soft constraint)
  (bind ?valida (if (and (>= ?percent 0.02) (<= ?percent 0.40)) then si else no))
  (assert (validacion-proporcion (menu-id ?id) (componente drink) (valida ?valida))))

(defrule ValidacionProporciones::validar-sanidad-basica
  (declare (salience 5))
  (fase (etapa validar-proporciones) (estado en-progreso))
  (menu-candidato (id ?id) (costes $?costes))
  (not (validacion-proporcion (menu-id ?id) (componente sanidad-basica)))
  =>
  (bind ?p1 (nth$ 1 $?costes))
  (bind ?p2 (nth$ 2 $?costes))
  (bind ?p3 (nth$ 3 $?costes))
  (bind ?total-food (+ ?p1 ?p2 ?p3))
  (bind ?p1-percent (/ ?p1 ?total-food))
  (bind ?p2-percent (/ ?p2 ?total-food))
  (bind ?p3-percent (/ ?p3 ?total-food))
  
  ;; El main debe ser el más caro, o al menos significativo
  (bind ?valida (if (and (> ?p2-percent ?p1-percent) (> ?p2-percent ?p3-percent)) then si else no))
  (assert (validacion-proporcion (menu-id ?id) (componente sanidad-basica) (valida ?valida))))

(defrule ValidacionProporciones::marcar-menu-validado-ok
  (declare (salience -5))
  (fase (etapa validar-proporciones) (estado en-progreso))
  (menu-candidato (id ?id))
  (validacion-proporcion (menu-id ?id) (componente starter) (valida si))
  (validacion-proporcion (menu-id ?id) (componente main) (valida si))
  (validacion-proporcion (menu-id ?id) (componente dessert) (valida si))
  (validacion-proporcion (menu-id ?id) (componente drink) (valida si))
  (not (menu-validado (menu-id ?id)))
  =>
  (assert (menu-validado (menu-id ?id) (todas-proporciones-ok si))))

(defrule ValidacionProporciones::marcar-menu-validado-fallback
  (declare (salience -10))
  (fase (etapa validar-proporciones) (estado en-progreso))
  (menu-candidato (id ?id))
  (validacion-proporcion (menu-id ?id) (componente sanidad-basica) (valida si))
  (not (menu-validado (menu-id ?id)))
  =>
  ;; Aunque falle alguna proporción, aceptar
  (assert (menu-validado (menu-id ?id) (todas-proporciones-ok si))))

(defrule ValidacionProporciones::eliminar-menu-invalido
  (declare (salience -15))
  (fase (etapa validar-proporciones) (estado en-progreso))
  ?menu <- (menu-candidato (id ?id))
  (not (menu-validado (menu-id ?id) (todas-proporciones-ok si)))
  =>
  (retract ?menu))

(defrule ValidacionProporciones::finalizar
  (declare (salience -20))
  ?fase <- (fase (etapa validar-proporciones) (estado en-progreso))
  =>
  (bind ?total (length$ (find-all-facts ((?m menu-candidato)) TRUE)))
  (printout t "[Validation] Menus after proportion validation: " ?total crlf)
  (retract ?fase)
  (assert (fase (etapa validar-proporciones) (estado finalizado)))
  (assert (fase (etapa seleccion-menues) (estado pendiente)))
  (focus Seleccion))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo Seleccion
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule Seleccion
  (import MAIN ?ALL)
  (export ?ALL))

(defrule Seleccion::activar
  ?fase <- (fase (etapa seleccion-menues) (estado pendiente))
  =>
  (retract ?fase)
  (assert (fase (etapa seleccion-menues) (estado en-progreso))))

(defrule Seleccion::seleccionar-trio
  (declare (salience -5))
  (fase (etapa seleccion-menues) (estado en-progreso))
  (pedido-activo (opciones-por-categoria ?opciones-deseadas))
  =>
  (bind ?candidatos (find-all-facts ((?m menu-candidato)) TRUE))
  (do-for-all-facts ((?s seleccion-final)) TRUE (retract ?s))
  (if (> (length$ ?candidatos) 0)
    then
      (bind ?ordenados (create$))
      (progn$ (?fact ?candidatos)
        (bind ?precio (fact-slot-value ?fact precio))
        (bind ?insertado FALSE)
        (bind ?pos 1)
        (while (and (<= ?pos (length$ ?ordenados)) (not ?insertado))
          (bind ?fact-pos (nth$ ?pos ?ordenados))
          (bind ?precio-pos (fact-slot-value ?fact-pos precio))
          (if (< ?precio ?precio-pos)
            then
              (bind ?ordenados (insert$ ?ordenados ?pos ?fact))
              (bind ?insertado TRUE))
          (bind ?pos (+ ?pos 1)))
        (if (not ?insertado)
          then (bind ?ordenados (insert$ ?ordenados (+ (length$ ?ordenados) 1) ?fact))))
      
      (bind ?total (length$ ?ordenados))
      (bind ?tercio (div ?total 3))
      (if (= ?tercio 0) then (bind ?tercio 1))
      
      (bind ?eco-fin (min ?total (* ?tercio 1)))
      (bind ?num-eco (min ?opciones-deseadas ?eco-fin))
      (bind ?contador-eco 1)
      (while (<= ?contador-eco ?num-eco)
        (bind ?idx (integer (+ 1 (* (- ?contador-eco 1) (/ (- ?eco-fin 1) (max 1 (- ?num-eco 0.01)))))))
        (bind ?fact (nth$ ?idx ?ordenados))
        (bind ?id (fact-slot-value ?fact id))
        (bind ?precio (fact-slot-value ?fact precio))
        (bind ?score (fact-slot-value ?fact puntuacion))
        (assert (seleccion-final (categoria economico) (opcion ?contador-eco) (menu ?id) (precio ?precio) (puntuacion ?score)))
        (bind ?contador-eco (+ ?contador-eco 1)))
      
      (bind ?med-ini (+ ?eco-fin 1))
      (bind ?med-fin (min ?total (* ?tercio 2)))
      (bind ?num-med (min ?opciones-deseadas (max 0 (- ?med-fin ?med-ini -1))))
      (if (> ?num-med 0)
        then
          (bind ?contador-med 1)
          (while (<= ?contador-med ?num-med)
            (bind ?idx (integer (+ ?med-ini (* (- ?contador-med 1) (/ (- ?med-fin ?med-ini) (max 1 (- ?num-med 0.01)))))))
            (bind ?fact (nth$ ?idx ?ordenados))
            (bind ?id (fact-slot-value ?fact id))
            (bind ?precio (fact-slot-value ?fact precio))
            (bind ?score (fact-slot-value ?fact puntuacion))
            (assert (seleccion-final (categoria medio) (opcion ?contador-med) (menu ?id) (precio ?precio) (puntuacion ?score)))
            (bind ?contador-med (+ ?contador-med 1))))
      
      (bind ?pre-ini (+ ?med-fin 1))
      (bind ?pre-fin ?total)
      (bind ?num-pre (min ?opciones-deseadas (max 0 (- ?pre-fin ?pre-ini -1))))
      (if (> ?num-pre 0)
        then
          (bind ?contador-pre 1)
          (while (<= ?contador-pre ?num-pre)
            (bind ?idx (integer (+ ?pre-ini (* (- ?contador-pre 1) (/ (- ?pre-fin ?pre-ini) (max 1 (- ?num-pre 0.01)))))))
            (bind ?fact (nth$ ?idx ?ordenados))
            (bind ?id (fact-slot-value ?fact id))
            (bind ?precio (fact-slot-value ?fact precio))
            (bind ?score (fact-slot-value ?fact puntuacion))
            (assert (seleccion-final (categoria premium) (opcion ?contador-pre) (menu ?id) (precio ?precio) (puntuacion ?score)))
            (bind ?contador-pre (+ ?contador-pre 1))))))

(defrule Seleccion::finalizar
  (declare (salience -10))
  ?fase <- (fase (etapa seleccion-menues) (estado en-progreso))
  =>
  (retract ?fase)
  (assert (fase (etapa seleccion-menues) (estado finalizado)))
  (focus Explicacion))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo Explicacion
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule Explicacion
  (import MAIN ?ALL)
  (import Seleccion ?ALL)
  (export ?ALL))

;; Template para almacenar explicaciones generadas
(deftemplate explicacion-generada
  (slot menu-id (type SYMBOL))
  (slot categoria (type SYMBOL) (allowed-symbols economico medio premium))
  (multislot razones))

;; Template para control de fase
(deftemplate fase-explicacion
  (slot estado (allowed-symbols pendiente procesando completado) (default pendiente)))

(defrule Explicacion::iniciar-fase
  (declare (salience 100))
  (fase (etapa seleccion-menues) (estado finalizado))
  (not (fase-explicacion))
  =>
  (assert (fase-explicacion (estado procesando))))

(defrule Explicacion::generar-explicacion-economico
  (declare (salience 50))
  (fase-explicacion (estado procesando))
  (seleccion-final (categoria economico) (menu ?menu-id))
  (menu-candidato (id ?menu-id) (platos $?platos) (bebida ?bebida-id))
  (pedido-activo (mostrar-explicacion ?mostrar-exp))
  (contexto (comensales ?comensales) (temporada ?temporada) (tipo-evento ?tipo-evento) (vino ?vino))
  ?ctx <- (contexto)
  (test (eq ?mostrar-exp si))
  (not (explicacion-generada (menu-id ?menu-id)))
  =>
  ;; Obtener los 3 platos del menú
  (bind ?p1 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 1 ?platos)))))
  (bind ?p2 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 2 ?platos)))))
  (bind ?p3 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 3 ?platos)))))
  
  ;; Generar explicaciones usando la función existente
  (bind ?explicaciones (generar-explicacion-menu ?p1 ?p2 ?p3 ?bebida-id ?ctx))
  
  ;; Guardar la explicación
  (assert (explicacion-generada 
    (menu-id ?menu-id)
    (categoria economico)
    (razones ?explicaciones))))

(defrule Explicacion::generar-explicacion-medio
  (declare (salience 50))
  (fase-explicacion (estado procesando))
  (seleccion-final (categoria medio) (menu ?menu-id))
  (menu-candidato (id ?menu-id) (platos $?platos) (bebida ?bebida-id))
  (pedido-activo (mostrar-explicacion ?mostrar-exp))
  (contexto (comensales ?comensales) (temporada ?temporada) (tipo-evento ?tipo-evento) (vino ?vino))
  ?ctx <- (contexto)
  (test (eq ?mostrar-exp si))
  (not (explicacion-generada (menu-id ?menu-id)))
  =>
  ;; Obtener los 3 platos del menú
  (bind ?p1 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 1 ?platos)))))
  (bind ?p2 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 2 ?platos)))))
  (bind ?p3 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 3 ?platos)))))
  
  ;; Generar explicaciones usando la función existente
  (bind ?explicaciones (generar-explicacion-menu ?p1 ?p2 ?p3 ?bebida-id ?ctx))
  
  ;; Guardar la explicación
  (assert (explicacion-generada 
    (menu-id ?menu-id)
    (categoria medio)
    (razones ?explicaciones))))

(defrule Explicacion::generar-explicacion-premium
  (declare (salience 50))
  (fase-explicacion (estado procesando))
  (seleccion-final (categoria premium) (menu ?menu-id))
  (menu-candidato (id ?menu-id) (platos $?platos) (bebida ?bebida-id))
  (pedido-activo (mostrar-explicacion ?mostrar-exp))
  (contexto (comensales ?comensales) (temporada ?temporada) (tipo-evento ?tipo-evento) (vino ?vino))
  ?ctx <- (contexto)
  (test (eq ?mostrar-exp si))
  (not (explicacion-generada (menu-id ?menu-id)))
  =>
  ;; Obtener los 3 platos del menú
  (bind ?p1 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 1 ?platos)))))
  (bind ?p2 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 2 ?platos)))))
  (bind ?p3 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id (nth$ 3 ?platos)))))
  
  ;; Generar explicaciones usando la función existente
  (bind ?explicaciones (generar-explicacion-menu ?p1 ?p2 ?p3 ?bebida-id ?ctx))
  
  ;; Guardar la explicación
  (assert (explicacion-generada 
    (menu-id ?menu-id)
    (categoria premium)
    (razones ?explicaciones))))

(defrule Explicacion::finalizar-fase
  (declare (salience -10))
  ?fase <- (fase-explicacion (estado procesando))
  =>
  (modify ?fase (estado completado))
  (focus Reporte))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Modulo Reporte
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(defmodule Reporte
  (import MAIN ?ALL)
  (import Explicacion ?ALL)
  (export ?ALL))

(defrule Reporte::encabezado
  (fase (etapa seleccion-menues) (estado finalizado))
  =>
  ;; Clear any previously shown titles so each run starts fresh
  (do-for-all-facts ((?t titulo-mostrado)) TRUE (retract ?t)))

(defrule Reporte::mostrar-economico
  (declare (salience 30))
  (fase (etapa seleccion-menues) (estado finalizado))
  (seleccion-final (categoria economico) (opcion ?num) (menu ?menu) (precio ?precio))
  (menu-candidato (id ?menu) (detalles $?nombres) (platos $?platos) (costes $?costes) (bebida ?bebida) (bebida-nombre ?nb))
  (pedido-activo (tipo-evento ?tipo-evento) (temporada ?temporada) (vino ?vino) 
                 (mostrar-explicacion ?mostrar-exp) (dietas-soft $?dietas-soft) 
                 (restricciones-ingredientes-soft $?restr-soft)
                 (opciones-por-categoria ?opciones-deseadas))
  (contexto (comensales ?guests))
  ?ctx <- (contexto)
  =>
  ;; Print a header for economico category only once per report
  (bind ?existing (find-all-facts ((?t titulo-mostrado)) (eq ?t:categoria economico)))
  (if (= (length$ ?existing) 0)
    then
      (printout t crlf "=== Budget-Friendly (Economico) ===" crlf)
      (assert (titulo-mostrado (categoria economico))))

  (printout t crlf "* Option " (- (+ ?opciones-deseadas 1) ?num) " (" ?precio " €/person) *" crlf)
  (bind ?total-event (* ?precio ?guests))
  
  ;; Crear vector del menú completo para validación de alternativas
  (bind ?menu-info (create$ (nth$ 1 ?platos) (nth$ 2 ?platos) (nth$ 3 ?platos) (+ (nth$ 1 ?costes) (nth$ 2 ?costes) (nth$ 3 ?costes))))

  ;; Starter con alternativas soft
  (printout t "  Starter: " (nth$ 1 ?nombres) " (" (nth$ 1 ?costes) " €)")
  (bind ?cumplidas-starter (obtener-restricciones-cumplidas (nth$ 1 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-starter) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-starter) "]"))
  (printout t crlf)
  (bind ?alt-starter (buscar-alternativas-por-dieta (nth$ 1 ?platos) starter $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-starter)
  (bind ?alt-starter-ing (buscar-alternativas-por-ingrediente (nth$ 1 ?platos) starter $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-starter-ing)
  
  ;; Main con alternativas soft
  (printout t "  Main: " (nth$ 2 ?nombres) " (" (nth$ 2 ?costes) " €)")
  (bind ?cumplidas-main (obtener-restricciones-cumplidas (nth$ 2 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-main) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-main) "]"))
  (printout t crlf)
  (bind ?alt-main (buscar-alternativas-por-dieta (nth$ 2 ?platos) main_course $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-main)
  (bind ?alt-main-ing (buscar-alternativas-por-ingrediente (nth$ 2 ?platos) main_course $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-main-ing)
  
  ;; Dessert con alternativas soft
  (printout t "  Dessert: " (nth$ 3 ?nombres) " (" (nth$ 3 ?costes) " €)")
  (bind ?cumplidas-dessert (obtener-restricciones-cumplidas (nth$ 3 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-dessert) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-dessert) "]"))
  (printout t crlf)
  (bind ?alt-dessert (buscar-alternativas-por-dieta (nth$ 3 ?platos) dessert $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-dessert)
  (bind ?alt-dessert-ing (buscar-alternativas-por-ingrediente (nth$ 3 ?platos) dessert $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-dessert-ing)
  
  (if (str-index "vino-trio" (str-cat ?bebida))
    then
      (printout t "  Wines: " ?nb " (" (nth$ 4 ?costes) " € paired per dish)" crlf)
    else
      (printout t "  Drink: " ?nb " (" (nth$ 4 ?costes) " €)" crlf))
  (printout t "  Total per person: " ?precio " € | Total event: " ?total-event " € (" ?guests " guests)" crlf)
  
  ;; Mostrar explicación si está disponible
  (if (eq ?mostrar-exp si)
    then
      (bind ?exp-facts (find-all-facts ((?e explicacion-generada)) 
                                        (and (eq ?e:menu-id ?menu) 
                                             (eq ?e:categoria economico))))
      (if (> (length$ ?exp-facts) 0)
        then
          (bind ?exp-fact (nth$ 1 ?exp-facts))
          (bind ?explicaciones (fact-slot-value ?exp-fact razones))
          
          (if (> (length$ ?explicaciones) 0)
            then
              (printout t "  Why: Budget-friendly choice" crlf)
              (progn$ (?exp ?explicaciones)
                (printout t "       • " ?exp crlf))))))

(defrule Reporte::mostrar-medio
  (declare (salience 20))
  (fase (etapa seleccion-menues) (estado finalizado))
  (seleccion-final (categoria medio) (opcion ?num) (menu ?menu) (precio ?precio))
  (menu-candidato (id ?menu) (detalles $?nombres) (platos $?platos) (costes $?costes) (bebida ?bebida) (bebida-nombre ?nb))
  (pedido-activo (tipo-evento ?tipo-evento) (temporada ?temporada) (vino ?vino) 
                 (mostrar-explicacion ?mostrar-exp) (dietas-soft $?dietas-soft) 
                 (restricciones-ingredientes-soft $?restr-soft)
                 (opciones-por-categoria ?opciones-deseadas))
  (contexto (comensales ?guests))
  ?ctx <- (contexto)
  =>
  ;; Print a header for medio category only once per report
  (bind ?existing (find-all-facts ((?t titulo-mostrado)) (eq ?t:categoria medio)))
  (if (= (length$ ?existing) 0)
    then
      (printout t crlf "=== Mid-range options (Medio) ===" crlf)
      (assert (titulo-mostrado (categoria medio))))

  (printout t crlf "* Option " (- (+ ?opciones-deseadas 1) ?num) " (" ?precio " €/person) *" crlf)
  (bind ?total-event (* ?precio ?guests))
  
  ;; Crear vector del menú completo para validación de alternativas
  (bind ?menu-info (create$ (nth$ 1 ?platos) (nth$ 2 ?platos) (nth$ 3 ?platos) (+ (nth$ 1 ?costes) (nth$ 2 ?costes) (nth$ 3 ?costes))))

  ;; Starter con alternativas soft
  (printout t "  Starter: " (nth$ 1 ?nombres) " (" (nth$ 1 ?costes) " €)")
  (bind ?cumplidas-starter (obtener-restricciones-cumplidas (nth$ 1 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-starter) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-starter) "]"))
  (printout t crlf)
  (bind ?alt-starter (buscar-alternativas-por-dieta (nth$ 1 ?platos) starter $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-starter)
  (bind ?alt-starter-ing (buscar-alternativas-por-ingrediente (nth$ 1 ?platos) starter $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-starter-ing)
  
  ;; Main con alternativas soft
  (printout t "  Main: " (nth$ 2 ?nombres) " (" (nth$ 2 ?costes) " €)")
  (bind ?cumplidas-main (obtener-restricciones-cumplidas (nth$ 2 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-main) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-main) "]"))
  (printout t crlf)
  (bind ?alt-main (buscar-alternativas-por-dieta (nth$ 2 ?platos) main_course $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-main)
  (bind ?alt-main-ing (buscar-alternativas-por-ingrediente (nth$ 2 ?platos) main_course $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-main-ing)
  
  ;; Dessert con alternativas soft
  (printout t "  Dessert: " (nth$ 3 ?nombres) " (" (nth$ 3 ?costes) " €)")
  (bind ?cumplidas-dessert (obtener-restricciones-cumplidas (nth$ 3 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-dessert) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-dessert) "]"))
  (printout t crlf)
  (bind ?alt-dessert (buscar-alternativas-por-dieta (nth$ 3 ?platos) dessert $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-dessert)
  (bind ?alt-dessert-ing (buscar-alternativas-por-ingrediente (nth$ 3 ?platos) dessert $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-dessert-ing)
  
  (if (str-index "vino-trio" (str-cat ?bebida))
    then
      (printout t "  Wines: " ?nb " (" (nth$ 4 ?costes) " € paired per dish)" crlf)
    else
      (printout t "  Drink: " ?nb " (" (nth$ 4 ?costes) " €)" crlf))
  (printout t "  Total per person: " ?precio " € | Total event: " ?total-event " € (" ?guests " guests)" crlf)
  
  ;; Mostrar explicación si está disponible
  (if (eq ?mostrar-exp si)
    then
      (bind ?exp-facts (find-all-facts ((?e explicacion-generada)) 
                                        (and (eq ?e:menu-id ?menu) 
                                             (eq ?e:categoria medio))))
      (if (> (length$ ?exp-facts) 0)
        then
          (bind ?exp-fact (nth$ 1 ?exp-facts))
          (bind ?explicaciones (fact-slot-value ?exp-fact razones))
          
          (if (> (length$ ?explicaciones) 0)
            then
              (printout t "  Why: Balanced quality-price option" crlf)
              (progn$ (?exp ?explicaciones)
                (printout t "       • " ?exp crlf))))))

(defrule Reporte::mostrar-premium
  (declare (salience 10))
  (fase (etapa seleccion-menues) (estado finalizado))
  (seleccion-final (categoria premium) (opcion ?num) (menu ?menu) (precio ?precio))
  (menu-candidato (id ?menu) (detalles $?nombres) (platos $?platos) (costes $?costes) (bebida ?bebida) (bebida-nombre ?nb))
  (pedido-activo (tipo-evento ?tipo-evento) (temporada ?temporada) (vino ?vino) 
                 (mostrar-explicacion ?mostrar-exp) (dietas-soft $?dietas-soft) 
                 (restricciones-ingredientes-soft $?restr-soft)
                 (opciones-por-categoria ?opciones-deseadas))
  (contexto (comensales ?guests))
  ?ctx <- (contexto)
  =>
  ;; Print a header for premium category only once per report
  (bind ?existing (find-all-facts ((?t titulo-mostrado)) (eq ?t:categoria premium)))
  (if (= (length$ ?existing) 0)
    then
      (printout t crlf "=== Premium selections (Premium) ===" crlf)
      (assert (titulo-mostrado (categoria premium))))

  (printout t crlf "* Option " (- (+ ?opciones-deseadas 1) ?num) " (" ?precio " €/person) *" crlf)
  (bind ?total-event (* ?precio ?guests))
  
  ;; Crear vector del menú completo para validación de alternativas
  (bind ?menu-info (create$ (nth$ 1 ?platos) (nth$ 2 ?platos) (nth$ 3 ?platos) (+ (nth$ 1 ?costes) (nth$ 2 ?costes) (nth$ 3 ?costes))))

  ;; Starter con alternativas soft
  (printout t "  Starter: " (nth$ 1 ?nombres) " (" (nth$ 1 ?costes) " €)")
  (bind ?cumplidas-starter (obtener-restricciones-cumplidas (nth$ 1 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-starter) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-starter) "]"))
  (printout t crlf)
  (bind ?alt-starter (buscar-alternativas-por-dieta (nth$ 1 ?platos) starter $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-starter)
  (bind ?alt-starter-ing (buscar-alternativas-por-ingrediente (nth$ 1 ?platos) starter $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-starter-ing)
  
  ;; Main con alternativas soft
  (printout t "  Main: " (nth$ 2 ?nombres) " (" (nth$ 2 ?costes) " €)")
  (bind ?cumplidas-main (obtener-restricciones-cumplidas (nth$ 2 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-main) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-main) "]"))
  (printout t crlf)
  (bind ?alt-main (buscar-alternativas-por-dieta (nth$ 2 ?platos) main_course $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-main)
  (bind ?alt-main-ing (buscar-alternativas-por-ingrediente (nth$ 2 ?platos) main_course $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-main-ing)
  
  ;; Dessert con alternativas soft
  (printout t "  Dessert: " (nth$ 3 ?nombres) " (" (nth$ 3 ?costes) " €)")
  (bind ?cumplidas-dessert (obtener-restricciones-cumplidas (nth$ 3 ?platos) $?dietas-soft $?restr-soft))
  (if (> (length$ ?cumplidas-dessert) 0)
    then (printout t " [" (formatear-restricciones-cumplidas ?cumplidas-dessert) "]"))
  (printout t crlf)
  (bind ?alt-dessert (buscar-alternativas-por-dieta (nth$ 3 ?platos) dessert $?dietas-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-dessert)
  (bind ?alt-dessert-ing (buscar-alternativas-por-ingrediente (nth$ 3 ?platos) dessert $?restr-soft ?menu-info))
  (imprimir-alternativas-soft ?alt-dessert-ing)
  
  (if (str-index "vino-trio" (str-cat ?bebida))
    then
      (printout t "  Wines: " ?nb " (" (nth$ 4 ?costes) " € paired per dish)" crlf)
    else
      (printout t "  Drink: " ?nb " (" (nth$ 4 ?costes) " €)" crlf))
  (printout t "  Total per person: " ?precio " € | Total event: " ?total-event " € (" ?guests " guests)" crlf)
  
  ;; Mostrar explicación si está disponible
  (if (eq ?mostrar-exp si)
    then
      (bind ?exp-facts (find-all-facts ((?e explicacion-generada)) 
                                        (and (eq ?e:menu-id ?menu) 
                                             (eq ?e:categoria premium))))
      (if (> (length$ ?exp-facts) 0)
        then
          (bind ?exp-fact (nth$ 1 ?exp-facts))
          (bind ?explicaciones (fact-slot-value ?exp-fact razones))
          
          (if (> (length$ ?explicaciones) 0)
            then
              (printout t "  Why: Premium, top-quality selection" crlf)
              (progn$ (?exp ?explicaciones)
                (printout t "       • " ?exp crlf))))))

(defrule Reporte::sin-resultados
  (declare (salience 5))
  (fase (etapa seleccion-menues) (estado finalizado))
  (not (seleccion-final (categoria premium)))
  (not (seleccion-final (categoria medio)))
  (not (seleccion-final (categoria economico)))
  =>
  (printout t crlf "No menus were found that satisfy the constraints." crlf))

(defrule Reporte::cierre
  (declare (salience -20))
  (fase (etapa seleccion-menues) (estado finalizado))
  =>
  (printout t crlf "=== End of proposal ===" crlf)
  (halt))