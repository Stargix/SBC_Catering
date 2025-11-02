;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DEFFACTS - Conocimiento Gastronómico Declarativo
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(deffacts conocimiento-gastronomico
  
  ;; ========== CATEGORÍAS INCOMPATIBLES ==========
  ;; Sopas y cremas no se combinan entre sí
  (categoria-incompatible (cat1 soup) (cat2 cream))
  (categoria-incompatible (cat1 soup) (cat2 broth))
  (categoria-incompatible (cat1 cream) (cat2 soup))
  (categoria-incompatible (cat1 cream) (cat2 broth))
  (categoria-incompatible (cat1 broth) (cat2 soup))
  (categoria-incompatible (cat1 broth) (cat2 cream))
  
  ;; Legumbres no con carbohidratos pesados
  (categoria-incompatible (cat1 legume) (cat2 pasta))
  (categoria-incompatible (cat1 legume) (cat2 rice))
  
  ;; Carbohidratos no se repiten
  (categoria-incompatible (cat1 pasta) (cat2 legume))
  (categoria-incompatible (cat1 pasta) (cat2 rice))
  (categoria-incompatible (cat1 pasta) (cat2 pasta))
  (categoria-incompatible (cat1 rice) (cat2 legume))
  (categoria-incompatible (cat1 rice) (cat2 pasta))
  (categoria-incompatible (cat1 rice) (cat2 rice))
  
  ;; Proteínas no se mezclan
  (categoria-incompatible (cat1 meat) (cat2 fish))
  (categoria-incompatible (cat1 meat) (cat2 poultry))
  (categoria-incompatible (cat1 meat) (cat2 egg))
  (categoria-incompatible (cat1 poultry) (cat2 meat))
  (categoria-incompatible (cat1 poultry) (cat2 fish))
  (categoria-incompatible (cat1 fish) (cat2 meat))
  (categoria-incompatible (cat1 fish) (cat2 poultry))
  (categoria-incompatible (cat1 egg) (cat2 meat))
  (categoria-incompatible (cat1 egg) (cat2 egg))
  
  ;; Tapas y snacks
  (categoria-incompatible (cat1 tapas) (cat2 snack))
  (categoria-incompatible (cat1 tapas) (cat2 soup))
  (categoria-incompatible (cat1 snack) (cat2 tapas))
  (categoria-incompatible (cat1 snack) (cat2 soup))
  
  ;; Verduras y ensaladas
  (categoria-incompatible (cat1 salad) (cat2 vegetable))
  (categoria-incompatible (cat1 vegetable) (cat2 salad))
  
  ;; Frutas no se repiten
  (categoria-incompatible (cat1 fruit) (cat2 fruit))
  
  ;; ========== SABORES COMPATIBLES ==========
  ;; Sweet es compatible con...
  (sabor-compatible (sabor1 sweet) (sabor2 salty))
  (sabor-compatible (sabor1 sweet) (sabor2 sour))
  
  ;; Salty es compatible con...
  (sabor-compatible (sabor1 salty) (sabor2 sweet))
  (sabor-compatible (sabor1 salty) (sabor2 umami))
  (sabor-compatible (sabor1 salty) (sabor2 fatty))
  
  ;; Sour es compatible con...
  (sabor-compatible (sabor1 sour) (sabor2 fatty))
  (sabor-compatible (sabor1 sour) (sabor2 sweet))
  (sabor-compatible (sabor1 sour) (sabor2 umami))
  
  ;; Bitter es compatible con...
  (sabor-compatible (sabor1 bitter) (sabor2 sweet))
  (sabor-compatible (sabor1 bitter) (sabor2 umami))
  (sabor-compatible (sabor1 bitter) (sabor2 fatty))
  
  ;; Umami es compatible con...
  (sabor-compatible (sabor1 umami) (sabor2 sour))
  (sabor-compatible (sabor1 umami) (sabor2 bitter))
  
  ;; Fatty es compatible con...
  (sabor-compatible (sabor1 fatty) (sabor2 sour))
  (sabor-compatible (sabor1 fatty) (sabor2 bitter))
  
  ;; ========== VINOS COMPATIBLES CON SABORES ==========
  ;; Vino seco (dry)
  (vino-compatible (subtype dry) (sabor salty))
  (vino-compatible (subtype dry) (sabor sour))
  (vino-compatible (subtype dry) (sabor fatty))
  
  ;; Vino afrutado (fruity)
  (vino-compatible (subtype fruity) (sabor sweet))
  (vino-compatible (subtype fruity) (sabor umami))
  
  ;; Vino joven (young)
  (vino-compatible (subtype young) (sabor bitter))
  (vino-compatible (subtype young) (sabor umami))
  
  ;; Vino con cuerpo (full-bodied)
  (vino-compatible (subtype full-bodied) (sabor fatty))
  (vino-compatible (subtype full-bodied) (sabor umami))
  
  ;; Rosado (rose)
  (vino-compatible (subtype rose) (sabor salty))
  (vino-compatible (subtype rose) (sabor sweet))
  (vino-compatible (subtype rose) (sabor umami))
  
  ;; Espumoso (sparkling)
  (vino-compatible (subtype sparkling) (sabor salty))
  (vino-compatible (subtype sparkling) (sabor fatty))
  (vino-compatible (subtype sparkling) (sabor sweet))
  
  ;; Dulce (sweet) - compatible con todos los sabores de postres
  (vino-compatible-postre (subtype sweet) (sabor sweet))
  (vino-compatible-postre (subtype sweet) (sabor umami))
  (vino-compatible-postre (subtype sweet) (sabor fatty))
  (vino-compatible-postre (subtype sparkling) (sabor sweet))
  (vino-compatible-postre (subtype sparkling) (sabor acidic))
  (vino-compatible-postre (subtype sparkling) (sabor fruity))
  
  ;; ========== ESTILOS POR EVENTO ==========
  (estilo-evento (evento wedding) (estilo sibarita) (prioridad prioridad-1))
  (estilo-evento (evento wedding) (estilo gourmete) (prioridad prioridad-1))
  (estilo-evento (evento wedding) (estilo classic) (prioridad prioridad-2))
  (estilo-evento (evento wedding) (estilo fusion) (prioridad prioridad-2))
  (estilo-evento (evento wedding) (estilo modern) (prioridad prioridad-3))
  
  (estilo-evento (evento christening) (estilo classic) (prioridad prioridad-1))
  (estilo-evento (evento christening) (estilo regional) (prioridad prioridad-1))
  (estilo-evento (evento christening) (estilo modern) (prioridad prioridad-2))
  
  (estilo-evento (evento communion) (estilo classic) (prioridad prioridad-1))
  (estilo-evento (evento communion) (estilo regional) (prioridad prioridad-1))
  (estilo-evento (evento communion) (estilo fusion) (prioridad prioridad-2))
  (estilo-evento (evento communion) (estilo suave) (prioridad prioridad-2))
  
  (estilo-evento (evento familiar) (estilo regional) (prioridad prioridad-1))
  (estilo-evento (evento familiar) (estilo classic) (prioridad prioridad-1))
  (estilo-evento (evento familiar) (estilo fusion) (prioridad prioridad-2))
  
  (estilo-evento (evento congress) (estilo classic) (prioridad prioridad-1))
  (estilo-evento (evento congress) (estilo modern) (prioridad prioridad-1))
  (estilo-evento (evento congress) (estilo fusion) (prioridad prioridad-2))
  (estilo-evento (evento congress) (estilo gourmete) (prioridad prioridad-2))
  
  (estilo-evento (evento corporate) (estilo classic) (prioridad prioridad-1))
  (estilo-evento (evento corporate) (estilo modern) (prioridad prioridad-1))
  (estilo-evento (evento corporate) (estilo fusion) (prioridad prioridad-2))
  (estilo-evento (evento corporate) (estilo gourmete) (prioridad prioridad-2))
  
  ;; ========== COMPLEJIDAD POR EVENTO ==========
  (complejidad-evento (evento wedding) (complejidad medium))
  (complejidad-evento (evento wedding) (complejidad high))
  
  (complejidad-evento (evento christening) (complejidad low))
  (complejidad-evento (evento christening) (complejidad medium))
  
  (complejidad-evento (evento communion) (complejidad low))
  (complejidad-evento (evento communion) (complejidad medium))
  
  (complejidad-evento (evento familiar) (complejidad low))
  (complejidad-evento (evento familiar) (complejidad medium))
  
  (complejidad-evento (evento congress) (complejidad medium))
  
  (complejidad-evento (evento corporate) (complejidad medium)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Funciones auxiliares de dominio (SIMPLIFICADAS)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(deffunction obtener-estilos-por-evento (?tipo-evento)
  "Retorna los estilos preferidos ordenados según el tipo de evento"
  (switch ?tipo-evento
    (case wedding then (return (create$ sibarita gourmete classic fusion modern)))
    (case christening then (return (create$ classic regional modern)))
    (case communion then (return (create$ classic regional fusion suave)))
    (case familiar then (return (create$ regional classic fusion)))
    (case congress then (return (create$ classic modern fusion gourmete)))
    (case corporate then (return (create$ classic modern fusion gourmete)))
    (default (return (create$ classic regional fusion modern gourmete sibarita)))))

(deffunction validar-estilo-evento (?estilos-plato ?tipo-evento)
  "Valida si el plato tiene algún estilo compatible con el evento"
  (bind ?estilos-evento (obtener-estilos-por-evento ?tipo-evento))
  
  ;; Si no hay estilos definidos en el plato, aceptar
  (if (= (length$ ?estilos-plato) 0)
    then (return TRUE))
  
  ;; Verificar si hay intersección entre estilos del plato y estilos del evento
  (progn$ (?estilo ?estilos-plato)
    (if (member$ ?estilo ?estilos-evento)
      then (return TRUE)))
  
  (return FALSE))

(deffunction validar-complejidad-evento (?complejidad-plato ?tipo-evento ?precio-max)
  "Valida si la complejidad del plato es apropiada para el evento"
  
  ;; Reglas específicas por evento
  (switch ?tipo-evento
    (case wedding then
      ;; wedding: complejidad media-alta
      ;; En presupuesto bajo, evitar alta en main course (se valida en crear-menu)
      (if (> ?precio-max 50)
        then (return (or (eq ?complejidad-plato medium) (eq ?complejidad-plato high)))
        else (return TRUE)))  ; En presupuesto bajo se valida en crear-menu
    
    (case christening then
      ;; christening: baja-media (familiar, platos sencillos)
      (return (or (eq ?complejidad-plato low) (eq ?complejidad-plato medium))))
    
    (case communion then
      ;; communion: baja-media (similar a christening)
      (return (or (eq ?complejidad-plato low) (eq ?complejidad-plato medium))))
    
    (case familiar then
      ;; Comidas familiares: baja-media (comfort, raciones familiares)
      (return (or (eq ?complejidad-plato low) (eq ?complejidad-plato medium))))
    
    (case congress then
      ;; Congresss: media (eficacia logística)
      (return (eq ?complejidad-plato medium)))
    
    (case corporate then
      ;; corporate: media (reproducibles, opcional ejecutivo)
      (return (eq ?complejidad-plato medium)))
    
    (default (return TRUE))))

(deffunction temporada-disponible (?temporadas ?evento)
  (if (or (member$ all ?temporadas)
          (eq ?evento none))
    then (return TRUE))
  (return (member$ ?evento ?temporadas)))

(deffunction incluye-todos (?requeridos ?presentes)
  (progn$ (?item ?requeridos)
    (if (not (member$ ?item ?presentes))
      then (return FALSE)))
  (return TRUE))

(deffunction contiene-algun (?prohibidos ?presentes)
  (progn$ (?item ?prohibidos)
    (if (member$ ?item ?presentes)
      then (return TRUE)))
  (return FALSE))

(deffunction interseccion-multifield (?listaA ?listaB)
  (bind ?resultado (create$))
  (progn$ (?item ?listaA)
    (if (and (member$ ?item ?listaB)
             (not (member$ ?item ?resultado)))
      then (bind ?resultado (create$ ?resultado ?item))))
  (return ?resultado))

(deffunction interseccion-multiple (?listaA ?listaB ?listaC)
  (return (interseccion-multifield (interseccion-multifield ?listaA ?listaB) ?listaC)))

(deffunction validar-temperatura-starter (?temperatura ?temporada)
  "Valida si la temperatura del plato entrante es apropiada para la estacion"
  (if (eq ?temporada summer)
    then
      (return (or (eq ?temperatura warm) (eq ?temperatura cold)))
    else (if (eq ?temporada winter)
            then
              (return (eq ?temperatura hot))
            else
              (return TRUE))))

(deffunction obtener-rango-calorias (?temporada)
  "Retorna el rango minimo y maximo de calorias segun la estacion"
  (if (eq ?temporada summer)
    then (return (create$ 550 950))
    else (if (eq ?temporada winter)
            then (return (create$ 850 1450))
            else (return (create$ 650 1250)))))

(deffunction validar-calorias-menu (?cal-total ?temporada)
  "Valida si el total de calorias del menu esta dentro del rango para la estacion"
  (bind ?rango (obtener-rango-calorias ?temporada))
  (bind ?min (nth$ 1 ?rango))
  (bind ?max (nth$ 2 ?rango))
  (return (and (>= ?cal-total ?min) (<= ?cal-total ?max))))

(deffunction sabores-compatibles (?sabor-origen)
  "Retorna los sabores compatibles - USA DEFFACTS"
  (bind ?resultado (create$))
  (do-for-all-facts ((?f sabor-compatible))
    (eq ?f:sabor1 ?sabor-origen)
    (bind ?resultado (create$ ?resultado (fact-slot-value ?f sabor2))))
  (return ?resultado))

(deffunction validar-compatibilidad-sabores (?sabores-primer ?sabores-segundo)
  "Valida si los sabores del primer y segundo plato son compatibles - USA DEFFACTS"
  (if (or (= (length$ ?sabores-primer) 0) (= (length$ ?sabores-segundo) 0))
    then (return TRUE))
  ;; Buscar si existe alguna compatibilidad entre los sabores
  (progn$ (?sabor-p1 ?sabores-primer)
    (progn$ (?sabor-p2 ?sabores-segundo)
      (bind ?comp (find-all-facts ((?f sabor-compatible))
                    (and (eq ?f:sabor1 ?sabor-p1)
                         (eq ?f:sabor2 ?sabor-p2))))
      (if (> (length$ ?comp) 0)
        then (return TRUE))))
  (return FALSE))

(deffunction validar-postre-tras-graso (?sabores-main ?categoria-postre ?sabores-postre)
  "Si el main es graso, el postre debe ser tipo fruit o sabor sour"
  (if (not (member$ fatty ?sabores-main))
    then (return TRUE))
  (return (or (eq ?categoria-postre fruit)
              (member$ sour ?sabores-postre))))

(deffunction categorias-incompatibles (?cat1 ?cat2)
  "Verifica si dos categorias son incompatibles - USA DEFFACTS"
  ;; Buscar si existe hecho de incompatibilidad
  (bind ?resultado (find-all-facts ((?f categoria-incompatible))
                     (and (eq ?f:cat1 ?cat1)
                          (eq ?f:cat2 ?cat2))))
  (return (> (length$ ?resultado) 0)))

(deffunction clasificar-categoria (?posicion)
  (bind ?clamped (max 0 (min 1 ?posicion)))
  (if (<= ?clamped 0.33) then (return economico))
  (if (<= ?clamped 0.66) then (return medio))
  (return premium))

(deffunction puntuacion-categoria (?posicion ?categoria)
  (bind ?clamped (max 0 (min 1 ?posicion)))
  (bind ?objetivo
    (if (eq ?categoria economico)
      then 0.0
      else (if (eq ?categoria medio)
              then 0.50
              else 1.0)))
  (bind ?dist (abs (- ?clamped ?objetivo)))
  (bind ?score (- 1 (* ?dist 2)))
  (if (< ?score 0) then (return 0))
  (return ?score))

(deffunction lista-unica (?lista)
  (bind ?resultado (create$))
  (progn$ (?item ?lista)
    (if (and (neq ?item nil) (not (member$ ?item ?resultado)))
      then (bind ?resultado (create$ ?resultado ?item))))
  (return ?resultado))

(deffunction recortar-lista (?lista ?limite)
  (if (or (<= ?limite 0) (= (length$ ?lista) 0))
    then (return (create$)))
  (bind ?tam (length$ ?lista))
  (bind ?n (if (< ?limite ?tam) then ?limite else ?tam))
  (return (subseq$ ?lista 1 ?n)))

