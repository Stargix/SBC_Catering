;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Sistema de bebidas
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(deffunction existe-bebida (?bebida-id)
  "Verifica si existe una bebida con ese ID"
  (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?bebida-id)))
  (return (> (length$ ?inst) 0)))

(deffunction obtener-bebida-por-id (?bebida-id)
  "Retorna el ID de bebida si existe, o busca alternativa"
  (if (existe-bebida ?bebida-id)
    then (return ?bebida-id))
  
  (if (existe-bebida water)
    then (return water))
  
  (bind ?any (find-instance ((?b bebida)) (eq ?b:alcohol no)))
  (if (> (length$ ?any) 0)
    then (return (send (nth$ 1 ?any) get-id)))
  
  (bind ?primera (find-instance ((?b bebida)) TRUE))
  (if (> (length$ ?primera) 0)
    then (return (send (nth$ 1 ?primera) get-id)))
  
  (return FALSE))

(deffunction es-vino-compatible (?subtype ?sabores ?tipo-plato)
  "Verifica si un vino es compatible con sabores y tipo de plato - USA DEFFACTS"
  ;; Para postres, usar reglas específicas
  (if (eq ?tipo-plato dessert)
    then
      (progn$ (?sabor ?sabores)
        (bind ?comp (find-all-facts ((?f vino-compatible-postre))
                      (and (eq ?f:subtype ?subtype)
                           (eq ?f:sabor ?sabor))))
        (if (> (length$ ?comp) 0)
          then (return TRUE)))
      (return FALSE))
  
  ;; Para starter y main, buscar compatibilidad general
  (progn$ (?sabor ?sabores)
    (bind ?comp (find-all-facts ((?f vino-compatible))
                  (and (eq ?f:subtype ?subtype)
                       (eq ?f:sabor ?sabor))))
    (if (> (length$ ?comp) 0)
      then (return TRUE)))
  
  (return FALSE))

(deffunction prioridad-vino (?subtype ?tipo-plato)
  "Retorna prioridad según tipo y si es para postre"
  (if (eq ?tipo-plato dessert)
    then
      (switch ?subtype
        (case sweet then 50)
        (case sparkling then 40)
        (default 5))
    else
      (switch ?subtype
        (case full-bodied then 25)
        (case fruity then 20)
        (case rose then 18)
        (case dry then 15)
        (case young then 12)
        (case sparkling then 10)
        (case aged then 10)
        (default 5))))

(deffunction seleccionar-vino-para-plato (?sabores ?tipo-plato ?bebidas-plato)
  "Selecciona el mejor vino compatible con un plato específico"
  (bind ?candidatos (create$))
  
  ;; Buscar en bebidas asociadas al plato
  (progn$ (?beb-id ?bebidas-plato)
    (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?beb-id)))
    (if (> (length$ ?inst) 0)
      then
        (bind ?b (nth$ 1 ?inst))
        (bind ?estilos (send ?b get-estilos))
        (if (or (member$ red-wine ?estilos) (member$ white-wine ?estilos))
          then
            (bind ?subtype (send ?b get-subtype))
            (if (es-vino-compatible ?subtype ?sabores ?tipo-plato)
              then (bind ?candidatos (create$ ?candidatos ?beb-id))))))
  
  ;; Si no hay candidatos, buscar en TODA la base de datos
  (if (= (length$ ?candidatos) 0)
    then
      (do-for-all-instances ((?b bebida)) TRUE
        (bind ?estilos (send ?b get-estilos))
        (if (or (member$ red-wine ?estilos) (member$ white-wine ?estilos))
          then
            (bind ?subtype (send ?b get-subtype))
            (if (es-vino-compatible ?subtype ?sabores ?tipo-plato)
              then (bind ?candidatos (create$ ?candidatos (send ?b get-id)))))))
  
  ;; FALLBACK para postres: si aún no hay candidatos, buscar cualquier vino sweet o sparkling
  (if (and (eq ?tipo-plato dessert) (= (length$ ?candidatos) 0))
    then
      (do-for-all-instances ((?b bebida)) TRUE
        (bind ?estilos (send ?b get-estilos))
        (if (or (member$ red-wine ?estilos) (member$ white-wine ?estilos))
          then
            (bind ?subtype (send ?b get-subtype))
            (if (or (eq ?subtype sweet) (eq ?subtype sparkling))
              then (bind ?candidatos (create$ ?candidatos (send ?b get-id)))))))
  
  ;; Clasificar candidatos por prioridad usando LISTAS PARALELAS
  (if (> (length$ ?candidatos) 0)
    then
      ;; Usar listas paralelas para evitar flatten de CLIPS
      (bind ?max-prioridad 0)
      (bind ?candidatos-ids (create$))
      (bind ?candidatos-prioridades (create$))
      
      (progn$ (?cand-id ?candidatos)
        (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?cand-id)))
        (if (> (length$ ?inst) 0)
          then
            (bind ?b (nth$ 1 ?inst))
            (bind ?subtype (send ?b get-subtype))
            (bind ?prior (prioridad-vino ?subtype ?tipo-plato))
            
            ;; Actualizar máxima prioridad
            (if (> ?prior ?max-prioridad)
              then (bind ?max-prioridad ?prior))
            
            ;; Guardar en listas paralelas
            (bind ?candidatos-ids (create$ ?candidatos-ids ?cand-id))
            (bind ?candidatos-prioridades (create$ ?candidatos-prioridades ?prior))))
      
      ;; Filtrar solo los de máxima prioridad
      (bind ?mejores (create$))
      (bind ?i 1)
      (while (<= ?i (length$ ?candidatos-ids))
        (bind ?cand-id (nth$ ?i ?candidatos-ids))
        (bind ?prior (nth$ ?i ?candidatos-prioridades))
        (if (= ?prior ?max-prioridad)
          then (bind ?mejores (create$ ?mejores ?cand-id)))
        (bind ?i (+ ?i 1)))
      
      ;; Seleccionar ALEATORIAMENTE entre los mejores
      (if (> (length$ ?mejores) 0)
        then
          (bind ?idx (+ 1 (mod (random) (length$ ?mejores))))
          (return (nth$ ?idx ?mejores)))
      
      ;; Fallback (no debería llegar aquí)
      (return (nth$ 1 ?candidatos)))
  
  (return FALSE))

(deffunction filtrar-bebidas-por-alcohol (?ids ?flag)
  (bind ?resultado (create$))
  (progn$ (?id ?ids)
    (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?id)))
    (if (> (length$ ?inst) 0)
      then
        (bind ?b (nth$ 1 ?inst))
        (if (eq (send ?b get-alcohol) ?flag)
          then (bind ?resultado (create$ ?resultado ?id)))))
  (return ?resultado))

(deffunction seleccionar-bebida-general (?candidatos ?pref-vino)
  "Selecciona UNA bebida general para todo el menú con aleatoriedad"
  
  ;; CASO 1: Prefiere VINO
  (if (eq ?pref-vino si)
    then
      (bind ?p2 (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:tipo main_course))))
      (if ?p2
        then
          (bind ?sabores (fact-slot-value ?p2 sabores))
          (bind ?bebidas-p2 (fact-slot-value ?p2 bebidas))
          (bind ?vino (seleccionar-vino-para-plato ?sabores main_course ?bebidas-p2))
          (if (neq ?vino FALSE)
            then (return ?vino)))
      
      ;; Si no hay vino compatible, seleccionar ALEATORIAMENTE entre todos los vinos
      (bind ?vinos (filtrar-bebidas-por-alcohol ?candidatos si))
      
      ;; Si no hay en candidatos, buscar en toda la BD
      (if (= (length$ ?vinos) 0)
        then
          (do-for-all-instances ((?b bebida)) TRUE
            (if (eq (send ?b get-alcohol) si)
              then (bind ?vinos (create$ ?vinos (send ?b get-id))))))
      
      (if (> (length$ ?vinos) 0)
        then
          (bind ?idx (+ 1 (mod (random) (length$ ?vinos))))
          (return (nth$ ?idx ?vinos)))
      
      (return water))
  
  ;; CASO 2: NO quiere alcohol
  (if (eq ?pref-vino no)
    then
      ;; Buscar primero en candidatos (bebidas sin alcohol)
      (bind ?sin-alcohol (filtrar-bebidas-por-alcohol ?candidatos no))
      
      ;; Si no hay en candidatos, buscar en TODA la base de datos
      (if (= (length$ ?sin-alcohol) 0)
        then
          (do-for-all-instances ((?b bebida)) TRUE
            (if (eq (send ?b get-alcohol) no)
              then (bind ?sin-alcohol (create$ ?sin-alcohol (send ?b get-id))))))
      
      ;; Priorizar té y refrescos sobre agua
      (bind ?preferidas (create$))
      (progn$ (?id ?sin-alcohol)
        (if (neq ?id water)  ; Excluir agua de preferidas
          then
            (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?id)))
            (if (> (length$ ?inst) 0)
              then
                (bind ?b (nth$ 1 ?inst))
                (bind ?estilos (send ?b get-estilos))
                ;; Buscar por estilos en vez de subtype
                (if (or (member$ tea ?estilos) 
                        (member$ herbal-tea ?estilos)
                        (member$ soft-drink ?estilos)
                        (member$ juice ?estilos)
                        (member$ hot-beverage ?estilos)
                        (member$ cold-beverage ?estilos))
                  then (bind ?preferidas (create$ ?preferidas ?id))))))
      
      ;; Si hay preferidas (té/refresco), seleccionar una
      (if (> (length$ ?preferidas) 0)
        then
          (bind ?idx (+ 1 (mod (random) (length$ ?preferidas))))
          (return (nth$ ?idx ?preferidas)))
      
      ;; Si solo hay agua o no hay preferidas, usar todas las sin alcohol
      (if (> (length$ ?sin-alcohol) 0)
        then
          (bind ?idx (+ 1 (mod (random) (length$ ?sin-alcohol))))
          (return (nth$ ?idx ?sin-alcohol))
        else (return water)))
  
  ;; CASO 3: Indistinto - ALEATORIO entre todos los candidatos
  (if (> (length$ ?candidatos) 0)
    then
      (bind ?idx (+ 1 (mod (random) (length$ ?candidatos))))
      (return (nth$ ?idx ?candidatos)))
  
  ;; Fallback final
  (return water))

(deffunction seleccionar-bebidas-menu (?bebidas-p1 ?bebidas-p2 ?bebidas-p3 
                                        ?sabores-p1 ?sabores-p2 ?sabores-p3
                                        ?pref-vino ?vinos-por-plato ?peticion-general)
  "Retorna (bebida-id precio-total nombre) o FALSE si falla"
  
  (if (and (symbolp ?peticion-general) 
           (neq ?peticion-general indistinto) 
           (neq ?peticion-general vinos-por-plato))
    then
      (if (existe-bebida ?peticion-general)
        then
          (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?peticion-general)))
          (bind ?b (nth$ 1 ?inst))
          (return (create$ ?peticion-general (send ?b get-precio) (send ?b get-nombre)))))
  
  (if (and (eq ?pref-vino si) (eq ?vinos-por-plato si))
    then
      (bind ?vino-p1 (seleccionar-vino-para-plato ?sabores-p1 starter ?bebidas-p1))
      (bind ?vino-p2 (seleccionar-vino-para-plato ?sabores-p2 main_course ?bebidas-p2))
      (bind ?vino-p3 (seleccionar-vino-para-plato ?sabores-p3 dessert ?bebidas-p3))
      
      (if (and (neq ?vino-p1 FALSE) (neq ?vino-p2 FALSE) (neq ?vino-p3 FALSE))
        then
          (bind ?inst1 (find-instance ((?b bebida)) (eq ?b:id ?vino-p1)))
          (bind ?inst2 (find-instance ((?b bebida)) (eq ?b:id ?vino-p2)))
          (bind ?inst3 (find-instance ((?b bebida)) (eq ?b:id ?vino-p3)))
          
          (bind ?b1 (nth$ 1 ?inst1))
          (bind ?b2 (nth$ 1 ?inst2))
          (bind ?b3 (nth$ 1 ?inst3))
          
          (bind ?precio-total (+ (send ?b1 get-precio) 
                                 (send ?b2 get-precio) 
                                 (send ?b3 get-precio)))
          
          (bind ?nombre-combinado (str-cat (send ?b1 get-nombre) 
                                           " + " (send ?b2 get-nombre) 
                                           " + " (send ?b3 get-nombre)))
          
          (return (create$ (sym-cat vino-trio__ ?vino-p1 __ ?vino-p2 __ ?vino-p3) 
                          ?precio-total 
                          ?nombre-combinado))))
  
  (bind ?todas-bebidas (lista-unica (create$ (expand$ ?bebidas-p1) 
                                             (expand$ ?bebidas-p2) 
                                             (expand$ ?bebidas-p3))))
  (bind ?bebida-id (seleccionar-bebida-general ?todas-bebidas ?pref-vino))
  
  (if (eq ?bebida-id FALSE)
    then (return FALSE))
  
  (bind ?bebida-id (obtener-bebida-por-id ?bebida-id))
  (if (eq ?bebida-id FALSE)
    then (return FALSE))
  
  (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?bebida-id)))
  (bind ?b (nth$ 1 ?inst))
  
  (return (create$ ?bebida-id (send ?b get-precio) (send ?b get-nombre))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Función de explicabilidad
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(deffunction generar-explicacion-menu (?p1 ?p2 ?p3 ?bebida-id ?ctx-fact)
  "Genera una explicación detallada de por qué un menú es válido"
  (bind ?explicaciones (create$))
  
  ;; Obtener datos del contexto
  (bind ?temporada (fact-slot-value ?ctx-fact temporada))
  (bind ?tipo-evento (fact-slot-value ?ctx-fact tipo-evento))
  (bind ?vino (fact-slot-value ?ctx-fact vino))
  (bind ?comensales (fact-slot-value ?ctx-fact comensales))
  
  ;; 1. Información de sabores y compatibilidad
  (bind $?p1-sabores (fact-slot-value ?p1 sabores))
  (bind $?p2-sabores (fact-slot-value ?p2 sabores))
  (bind $?p3-sabores (fact-slot-value ?p3 sabores))
  
  ;; Explicar compatibilidad de sabores entre starter y main
  (if (> (length$ $?p1-sabores) 0)
    then
      (bind ?sabor-principal-p1 (nth$ 1 $?p1-sabores))
      (bind ?nombre-sabor-p1 
        (switch ?sabor-principal-p1
          (case sweet then "sweet")
          (case salty then "salty")
          (case sour then "acidic")
          (case bitter then "bitter")
          (case umami then "umami")
          (case fatty then "fatty")
          (default "distinctive")))
      
      (progn$ (?sabor-p2 $?p2-sabores)
        (bind ?compatibles (sabores-compatibles ?sabor-principal-p1))
        (if (member$ ?sabor-p2 ?compatibles)
          then
            (bind ?nombre-sabor-p2 
              (switch ?sabor-p2
                (case sweet then "sweet")
                (case salty then "savory")
                (case sour then "tangy")
                (case bitter then "bitter")
                (case umami then "umami")
                (case fatty then "fatty")
                (default "complementary")))
            (bind ?explicaciones 
              (create$ ?explicaciones 
                (str-cat "Starter's " ?nombre-sabor-p1 " harmonizes with main's " ?nombre-sabor-p2)))
            (break))))
  
  ;; 2. Explicar compatibilidad postre tras plato graso
  (if (member$ fatty $?p2-sabores)
    then
      (bind ?p3-categoria (fact-slot-value ?p3 categoria))
      (if (eq ?p3-categoria fruit)
        then
          (bind ?explicaciones 
            (create$ ?explicaciones 
              "Fruit dessert refreshes palate after fatty main course"))
        else (if (member$ sour $?p3-sabores)
                then
                  (bind ?explicaciones 
                    (create$ ?explicaciones 
                      "Tangy dessert cleanses palate after fatty main")))))
  
  ;; 3. Explicar temperatura del starter según temporada
  (bind ?p1-temperatura (fact-slot-value ?p1 temperatura))
  (if (and (neq ?temporada none) (neq ?temporada all))
    then
      (switch ?temporada
        (case summer then
          (if (eq ?p1-temperatura cold)
            then (bind ?explicaciones 
                  (create$ ?explicaciones "Cold starter appropriate for summer season"))
            else (if (eq ?p1-temperatura warm)
                    then (bind ?explicaciones 
                          (create$ ?explicaciones "Warm starter suitable for summer")))))
        (case winter then
          (if (eq ?p1-temperatura hot)
            then (bind ?explicaciones 
                  (create$ ?explicaciones "Hot starter perfect for winter season"))))
        (case spring then
          (bind ?explicaciones 
            (create$ ?explicaciones "Seasonal spring starter selection")))
        (case autumn then
          (bind ?explicaciones 
            (create$ ?explicaciones "Seasonal autumn starter selection")))))
  
  ;; 4. Explicar calorías según temporada
  (if (and (neq ?temporada none) (neq ?temporada all))
    then
      (bind ?p1-cal (fact-slot-value ?p1 cal))
      (bind ?p2-cal (fact-slot-value ?p2 cal))
      (bind ?p3-cal (fact-slot-value ?p3 cal))
      (bind ?cal-total (+ ?p1-cal ?p2-cal ?p3-cal))
      
      (if (eq ?temporada summer)
        then
          (if (< ?cal-total 800)
            then (bind ?explicaciones 
                  (create$ ?explicaciones 
                    (str-cat "Light menu (" ?cal-total " kcal) for summer"))))
        else (if (eq ?temporada winter)
                then
                  (if (> ?cal-total 1000)
                    then (bind ?explicaciones 
                          (create$ ?explicaciones 
                            (str-cat "Hearty menu (" ?cal-total " kcal) for winter")))))))
  
  ;; 5. Explicar incompatibilidades evitadas de categorías
  (bind ?p1-categoria (fact-slot-value ?p1 categoria))
  (bind ?p2-categoria (fact-slot-value ?p2 categoria))
  (bind ?p3-categoria (fact-slot-value ?p3 categoria))
  
  (if (and (or (eq ?p1-categoria salad) (eq ?p1-categoria vegetable))
           (or (eq ?p2-categoria meat) (eq ?p2-categoria fish) (eq ?p2-categoria poultry)))
    then
      (bind ?p1-tipo-texto (if (eq ?p1-categoria salad) then "salad" else "vegetable"))
      (bind ?p2-tipo-texto 
        (switch ?p2-categoria
          (case meat then "meat")
          (case fish then "fish")
          (case poultry then "poultry")
          (default "protein")))
      (bind ?explicaciones 
        (create$ ?explicaciones 
          (str-cat "Progression from " ?p1-tipo-texto " starter to " ?p2-tipo-texto " main"))))
  
  (if (and (or (eq ?p2-categoria rice) (eq ?p2-categoria pasta))
           (neq ?p3-categoria fruit))
    then
      (bind ?carb-tipo (if (eq ?p2-categoria rice) then "rice" else "pasta"))
      (bind ?explicaciones 
        (create$ ?explicaciones 
          (str-cat ?carb-tipo " main balanced with non-fruit dessert"))))
  
  ;; 6. Explicar vino/bebida
  (if (str-index "vino-trio" (str-cat ?bebida-id))
    then
      ;; Extraer los 3 IDs de vinos del vino-trio
      ;; Formato: vino-trio__ID1__ID2__ID3
      (bind ?bebida-str (str-cat ?bebida-id))
      (bind ?pos1 (str-index "__" ?bebida-str))
      
      (if ?pos1
        then
          (bind ?resto1 (sub-string (+ ?pos1 2) (str-length ?bebida-str) ?bebida-str))
          (bind ?pos2 (str-index "__" ?resto1))
          
          (if ?pos2
            then
              (bind ?vino-p1-id (sym-cat (sub-string 1 (- ?pos2 1) ?resto1)))
              (bind ?resto2 (sub-string (+ ?pos2 2) (str-length ?resto1) ?resto1))
              (bind ?pos3 (str-index "__" ?resto2))
              
              (if ?pos3
                then
                  (bind ?vino-p2-id (sym-cat (sub-string 1 (- ?pos3 1) ?resto2)))
                  (bind ?vino-p3-id (sym-cat (sub-string (+ ?pos3 2) (str-length ?resto2) ?resto2)))
                  
                  ;; Explicar vino para starter
                  (bind ?inst1 (find-instance ((?b bebida)) (eq ?b:id ?vino-p1-id)))
                  (if (> (length$ ?inst1) 0)
                    then
                      (bind ?b1 (nth$ 1 ?inst1))
                      (bind ?subtype1 (send ?b1 get-subtype))
                      (bind ?estilos1 (send ?b1 get-estilos))
                      
                      (if (member$ rose ?estilos1)
                        then
                          (if (member$ umami $?p1-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones "Rosé wine pairs with umami flavors in starter"))
                            else (if (member$ spicy $?p1-sabores)
                                    then (bind ?explicaciones 
                                          (create$ ?explicaciones "Rosé wine complements spicy starter"))
                                    else (if (member$ salty $?p1-sabores)
                                            then (bind ?explicaciones 
                                                  (create$ ?explicaciones "Rosé wine cuts saltiness of starter"))
                                            else (bind ?explicaciones 
                                                  (create$ ?explicaciones "Rosé wine enhances starter flavors"))))))
                      
                      (if (member$ white-wine ?estilos1)
                        then
                          (bind ?tipo-vino 
                            (switch ?subtype1
                              (case dry then "Dry white wine")
                              (case fruity then "Fruity white wine")
                              (case sparkling then "Sparkling wine")
                              (default "White wine")))
                          
                          (if (member$ sour $?p1-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones 
                                    (str-cat ?tipo-vino " balances acidity in starter")))
                            else (if (member$ salty $?p1-sabores)
                                    then (bind ?explicaciones 
                                          (create$ ?explicaciones 
                                            (str-cat ?tipo-vino " cuts saltiness of starter")))
                                    else (if (member$ fatty $?p1-sabores)
                                            then (bind ?explicaciones 
                                                  (create$ ?explicaciones 
                                                    (str-cat ?tipo-vino " cuts fattiness of starter")))
                                            else (bind ?explicaciones 
                                                  (create$ ?explicaciones 
                                                    (str-cat ?tipo-vino " pairs well with starter")))))))
                      
                      (if (member$ red-wine ?estilos1)
                        then
                          (bind ?tipo-vino 
                            (switch ?subtype1
                              (case full-bodied then "Full-bodied red wine")
                              (case young then "Young red wine")
                              (default "Red wine")))
                          
                          (if (member$ umami $?p1-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones 
                                    (str-cat ?tipo-vino " enhances umami in starter")))
                            else (if (member$ fatty $?p1-sabores)
                                    then (bind ?explicaciones 
                                          (create$ ?explicaciones 
                                            (str-cat ?tipo-vino " complements fatty starter")))
                                    else (bind ?explicaciones 
                                          (create$ ?explicaciones 
                                            (str-cat ?tipo-vino " pairs well with starter")))))))
                  
                  ;; Explicar vino para main course
                  (bind ?inst2 (find-instance ((?b bebida)) (eq ?b:id ?vino-p2-id)))
                  (if (> (length$ ?inst2) 0)
                    then
                      (bind ?b2 (nth$ 1 ?inst2))
                      (bind ?subtype2 (send ?b2 get-subtype))
                      (bind ?estilos2 (send ?b2 get-estilos))
                      
                      (if (member$ red-wine ?estilos2)
                        then
                          (bind ?tipo-vino 
                            (switch ?subtype2
                              (case full-bodied then "Full-bodied red wine")
                              (case young then "Young red wine")
                              (case aged then "Aged red wine")
                              (default "Red wine")))
                          
                          (if (member$ fatty $?p2-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones 
                                    (str-cat ?tipo-vino " complements fatty main course")))
                            else (if (member$ umami $?p2-sabores)
                                    then (bind ?explicaciones 
                                          (create$ ?explicaciones 
                                            (str-cat ?tipo-vino " enhances umami flavors in main")))
                                    else (bind ?explicaciones 
                                          (create$ ?explicaciones 
                                            (str-cat ?tipo-vino " pairs well with main course"))))))
                      
                      (if (member$ white-wine ?estilos2)
                        then
                          (bind ?tipo-vino 
                            (switch ?subtype2
                              (case dry then "Dry white wine")
                              (case fruity then "Fruity white wine")
                              (case sparkling then "Sparkling wine")
                              (default "White wine")))
                          
                          (if (member$ sour $?p2-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones 
                                    (str-cat ?tipo-vino " balances acidity in main")))
                            else (if (member$ salty $?p2-sabores)
                                    then (bind ?explicaciones 
                                          (create$ ?explicaciones 
                                            (str-cat ?tipo-vino " cuts saltiness of main")))
                                    else (if (member$ fatty $?p2-sabores)
                                            then (bind ?explicaciones 
                                                  (create$ ?explicaciones 
                                                    (str-cat ?tipo-vino " cuts fattiness of main")))
                                            else (bind ?explicaciones 
                                                  (create$ ?explicaciones 
                                                    (str-cat ?tipo-vino " pairs well with main course")))))))
                      
                      (if (member$ rose ?estilos2)
                        then
                          (if (member$ spicy $?p2-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones "Rosé wine refreshes spicy main flavors"))
                            else (if (member$ umami $?p2-sabores)
                                    then (bind ?explicaciones 
                                          (create$ ?explicaciones "Rosé wine pairs with umami in main"))
                                    else (bind ?explicaciones 
                                          (create$ ?explicaciones "Rosé wine pairs well with main course"))))))
                  
                  ;; Explicar vino para dessert
                  (bind ?inst3 (find-instance ((?b bebida)) (eq ?b:id ?vino-p3-id)))
                  (if (> (length$ ?inst3) 0)
                    then
                      (bind ?b3 (nth$ 1 ?inst3))
                      (bind ?subtype3 (send ?b3 get-subtype))
                      (bind ?estilos3 (send ?b3 get-estilos))
                      
                      (if (eq ?subtype3 sweet)
                        then (bind ?explicaciones 
                              (create$ ?explicaciones "Sweet wine complements sweet dessert"))
                        else (if (eq ?subtype3 sparkling)
                                then (bind ?explicaciones 
                                      (create$ ?explicaciones "Sparkling wine pairs perfectly with dessert"))
                                else (if (member$ white-wine ?estilos3)
                                        then (bind ?explicaciones 
                                              (create$ ?explicaciones "White wine enhances dessert experience"))
                                        else (bind ?explicaciones 
                                              (create$ ?explicaciones "Wine selection enhances dessert experience")))))))))
    else
      (bind ?inst (find-instance ((?b bebida)) (eq ?b:id ?bebida-id)))
      (if (> (length$ ?inst) 0)
        then
          (bind ?b (nth$ 1 ?inst))
          (bind ?subtype (send ?b get-subtype))
          (bind ?estilos (send ?b get-estilos))
          (bind ?alcohol (send ?b get-alcohol))
          
          (if (eq ?alcohol si)
            then
              ;; Explicar vino específico
              (if (member$ red-wine ?estilos)
                then
                  (bind ?tipo-vino 
                    (switch ?subtype
                      (case full-bodied then "Full-bodied red wine")
                      (case young then "Young red wine")
                      (case aged then "Aged red wine")
                      (default "Red wine")))
                  
                  (if (member$ fatty $?p2-sabores)
                    then (bind ?explicaciones 
                          (create$ ?explicaciones 
                            (str-cat ?tipo-vino " complements fatty main course")))
                    else (if (member$ umami $?p2-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones 
                                    (str-cat ?tipo-vino " enhances umami flavors in main"))))))
              
              (if (member$ white-wine ?estilos)
                then
                  (bind ?tipo-vino 
                    (switch ?subtype
                      (case dry then "Dry white wine")
                      (case fruity then "Fruity white wine")
                      (case sparkling then "Sparkling wine")
                      (default "White wine")))
                  
                  (if (member$ sour $?p2-sabores)
                    then (bind ?explicaciones 
                          (create$ ?explicaciones 
                            (str-cat ?tipo-vino " balances acidity in main")))
                    else (if (member$ salty $?p2-sabores)
                            then (bind ?explicaciones 
                                  (create$ ?explicaciones 
                                    (str-cat ?tipo-vino " cuts saltiness of main"))))))
              
              (if (member$ rose ?estilos)
                then
                  (if (member$ spicy $?p2-sabores)
                    then (bind ?explicaciones 
                          (create$ ?explicaciones "Rosé wine refreshes spicy main flavors"))
                    else (bind ?explicaciones 
                          (create$ ?explicaciones "Rosé wine pairs well with diverse flavors"))))
              
              (if (and (eq ?subtype sweet) (member$ sweet $?p3-sabores))
                then (bind ?explicaciones 
                      (create$ ?explicaciones "Sweet wine complements sweet dessert")))
            
            else
              ;; Bebida sin alcohol
              (if (or (member$ tea ?estilos) (member$ herbal-tea ?estilos))
                then (bind ?explicaciones 
                      (create$ ?explicaciones "Herbal tea pairing for non-alcoholic option"))
                else (if (member$ juice ?estilos)
                        then (bind ?explicaciones 
                              (create$ ?explicaciones "Fresh juice complements dishes"))
                        else (if (member$ soft-drink ?estilos)
                                then (bind ?explicaciones 
                                      (create$ ?explicaciones "Refreshing soft drink option"))))))))
  
  ;; 7. Explicar complejidad según evento
  (if (neq ?tipo-evento ninguno)
    then
      (bind ?p2-complejidad (fact-slot-value ?p2 complejidad))
      (switch ?tipo-evento
        (case wedding then
          (if (eq ?p2-complejidad high)
            then (bind ?explicaciones 
                  (create$ ?explicaciones "High-complexity main course suitable for wedding celebration"))))
        (case christening then
          (if (or (eq ?p2-complejidad low) (eq ?p2-complejidad medium))
            then (bind ?explicaciones 
                  (create$ ?explicaciones "Family-friendly low-medium complexity for christening"))))
        (case familiar then
          (if (eq ?p2-complejidad low)
            then (bind ?explicaciones 
                  (create$ ?explicaciones "Low-complexity comfort dishes for family gathering"))))
        (case congress then
          (if (eq ?p2-complejidad medium)
            then (bind ?explicaciones 
                  (create$ ?explicaciones "Medium-complexity dishes for efficient congress service"))))
        (case corporate then
          (if (eq ?p2-complejidad medium)
            then (bind ?explicaciones 
                  (create$ ?explicaciones "Medium-complexity professional dishes for corporate event"))))))
  
  ;; 8. Explicar categorías incompatibles evitadas (más detallado)
  (if (and (eq ?p1-categoria soup) (neq ?p2-categoria cream) (neq ?p2-categoria broth))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Soup starter without cream/broth main avoids repetition")))
  
  (if (and (eq ?p2-categoria meat) (neq ?p3-categoria meat))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Meat main without meat dessert avoids protein overload")))
  
  (if (and (eq ?p2-categoria fish) (neq ?p1-categoria fish))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Fish main without fish starter avoids seafood repetition")))
  
  (if (and (member$ pasta (create$ ?p1-categoria ?p2-categoria)) 
           (not (member$ pasta (create$ ?p3-categoria))))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Pasta in starter/main not repeated in dessert")))
  
  ;; 9. Explicar dietas cumplidas
  (bind ?p1-dietas (fact-slot-value ?p1 dietas))
  (bind ?p2-dietas (fact-slot-value ?p2 dietas))
  (bind ?p3-dietas (fact-slot-value ?p3 dietas))
  (bind ?dietas-req (fact-slot-value ?ctx-fact dietas))
  
  (if (> (length$ ?dietas-req) 0)
    then
      (progn$ (?dieta ?dietas-req)
        (if (and (member$ ?dieta ?p1-dietas)
                 (member$ ?dieta ?p2-dietas)
                 (member$ ?dieta ?p3-dietas))
          then (bind ?explicaciones 
                (create$ ?explicaciones 
                  (str-cat "All dishes meet " ?dieta " diet"))))))
  
  ;; 10. Explicar estilos según evento
  (if (neq ?tipo-evento ninguno)
    then
      (bind ?p1-estilos (fact-slot-value ?p1 estilos))
      (bind ?p2-estilos (fact-slot-value ?p2 estilos))
      (bind ?estilos-evento (obtener-estilos-por-evento ?tipo-evento))
      
      (progn$ (?estilo ?p2-estilos)
        (if (member$ ?estilo ?estilos-evento)
          then
            (bind ?nombre-estilo
              (switch ?estilo
                (case sibarita then "gourmet")
                (case gourmete then "haute cuisine")
                (case classic then "classic")
                (case fusion then "fusion")
                (case modern then "modern")
                (case regional then "regional")
                (case suave then "mild")
                (default (str-cat ?estilo))))
            (bind ?nombre-evento
              (switch ?tipo-evento
                (case wedding then "wedding")
                (case christening then "christening")
                (case communion then "communion")
                (case familiar then "family gathering")
                (case congress then "congress")
                (case corporate then "corporate event")
                (default "event")))
            (bind ?explicaciones 
              (create$ ?explicaciones 
                (str-cat ?nombre-estilo " style main course fits " ?nombre-evento)))
            (break))))

  ;; 11. Explicar compatibilidad de vino con múltiples sabores
  (if (and (not (str-index "vino-trio" (str-cat ?bebida-id)))
           (> (length$ ?inst) 0))
    then
      (bind ?b (nth$ 1 ?inst))
      (bind ?estilos (send ?b get-estilos))
      
      ;; Contar cuántos platos son compatibles con el vino
      (bind ?platos-compatibles 0)
      (if (or (member$ red-wine ?estilos) (member$ white-wine ?estilos) (member$ rose ?estilos))
        then
          (bind ?subtype (send ?b get-subtype))
          (if (es-vino-compatible ?subtype $?p1-sabores starter)
            then (bind ?platos-compatibles (+ ?platos-compatibles 1)))
          (if (es-vino-compatible ?subtype $?p2-sabores main_course)
            then (bind ?platos-compatibles (+ ?platos-compatibles 1)))
          (if (es-vino-compatible ?subtype $?p3-sabores dessert)
            then (bind ?platos-compatibles (+ ?platos-compatibles 1)))
          
          (if (>= ?platos-compatibles 2)
            then (bind ?explicaciones 
                  (create$ ?explicaciones 
                    (str-cat "Wine pairs well with " ?platos-compatibles " courses"))))))

  ;; 12. Explicar repetición de categorías evitada
  (if (and (neq ?p1-categoria ?p2-categoria)
           (neq ?p2-categoria ?p3-categoria)
           (neq ?p1-categoria ?p3-categoria))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Varied dish categories throughout (no repetition)")))

  ;; 13. Explicar si hay sabores que se repiten intencionalmente
  (bind ?sabores-comunes-1-2 (interseccion-multifield $?p1-sabores $?p2-sabores))
  (if (> (length$ ?sabores-comunes-1-2) 0)
    then
      (bind ?sabor-comun (nth$ 1 ?sabores-comunes-1-2))
      (bind ?nombre-sabor
        (switch ?sabor-comun
          (case umami then "umami")
          (case sour then "sour")
          (case sweet then "sweet")
          (case salty then "salty")
          (case bitter then "bitter")
          (case fatty then "fatty")
          (default "flavor")))
      (bind ?explicaciones 
        (create$ ?explicaciones 
          (str-cat "Recurring " ?nombre-sabor " in starter and main creates coherence"))))

  ;; 14. Explicar si NO hay restricciones de ingredientes
  (bind ?pedido-restricciones (fact-slot-value ?ctx-fact restricciones))
  (if (and (> (length$ ?pedido-restricciones) 0)
           (not (contiene-algun ?pedido-restricciones (fact-slot-value ?p1 ingredientes)))
           (not (contiene-algun ?pedido-restricciones (fact-slot-value ?p2 ingredientes)))
           (not (contiene-algun ?pedido-restricciones (fact-slot-value ?p3 ingredientes))))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Avoids all restricted ingredients")))

  ;; 15. Explicar capacidad de comensales
  (bind ?max-comensales-min (min (fact-slot-value ?p1 max-comensales)
                                  (fact-slot-value ?p2 max-comensales)
                                  (fact-slot-value ?p3 max-comensales)))
  (if (>= ?max-comensales-min ?comensales)
    then
      (if (>= ?comensales 50)
        then (bind ?explicaciones 
              (create$ ?explicaciones 
                (str-cat "Scalable for large event (" ?comensales " guests)")))))

  ;; 16. Explicar balance de temperaturas
  (bind ?p2-temperatura (fact-slot-value ?p2 temperatura))
  (bind ?tiene-calor FALSE)
  (bind ?tiene-frio FALSE)
  (if (eq ?p1-temperatura hot) then (bind ?tiene-calor TRUE))
  (if (eq ?p2-temperatura hot) then (bind ?tiene-calor TRUE))
  (if (eq ?p1-temperatura cold) then (bind ?tiene-frio TRUE))
  (if (and ?tiene-calor ?tiene-frio)
    then (bind ?explicaciones 
          (create$ ?explicaciones "Temperature contrast between hot and cold courses")))

  ;; 17. Explicar si hay legumbres sin repetición de carbohidratos
  (if (and (eq ?p1-categoria legume)
           (neq ?p2-categoria rice)
           (neq ?p2-categoria pasta))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Legume starter without carb-heavy (rice/pasta) main")))

  ;; 18. Explicar combinación proteínas diferentes
  (bind ?proteinas-diferentes 0)
  (if (member$ ?p1-categoria (create$ meat fish poultry))
    then (bind ?proteinas-diferentes (+ ?proteinas-diferentes 1)))
  (if (member$ ?p2-categoria (create$ meat fish poultry))
    then (bind ?proteinas-diferentes (+ ?proteinas-diferentes 1)))
  
  (if (and (= ?proteinas-diferentes 2)
           (neq ?p1-categoria ?p2-categoria))
    then
      (bind ?nombre-p1
        (switch ?p1-categoria
          (case meat then "meat")
          (case fish then "fish")
          (case poultry then "poultry")
          (default "protein")))
      (bind ?nombre-p2
        (switch ?p2-categoria
          (case meat then "meat")
          (case fish then "fish")
          (case poultry then "poultry")
          (default "protein")))
      (bind ?explicaciones 
        (create$ ?explicaciones 
          (str-cat "Diverse proteins: " ?nombre-p1 " to " ?nombre-p2))))

  ;; 19. Explicar si evita huevo con carne
  (if (and (eq ?p1-categoria egg)
           (not (member$ ?p2-categoria (create$ meat))))
    then (bind ?explicaciones 
          (create$ ?explicaciones "Egg starter without heavy meat main avoids overload")))

  ;; 20. Explicar tapas/snack evitando conflictos
  (if (or (eq ?p1-categoria tapas) (eq ?p1-categoria snack))
    then
      (if (and (neq ?p2-categoria soup)
               (neq ?p2-categoria tapas)
               (neq ?p2-categoria snack))
        then
          (bind ?tipo-starter (if (eq ?p1-categoria tapas) then "Tapas" else "Snack"))
          (bind ?explicaciones 
            (create$ ?explicaciones 
              (str-cat ?tipo-starter " starter transitions to substantial main")))))

  (return ?explicaciones))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Función para encontrar alternativas según dietas soft
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(deffunction validar-menu-completo (?menu-completo)
  "Valida que menu-completo sea un multifield con al menos 4 elementos"
  (and (multifieldp ?menu-completo) (>= (length$ ?menu-completo) 4)))

(deffunction filtrar-alternativas-validas (?alternativas ?precio-original ?tipo-plato ?menu-completo)
  "Filtra alternativas aplicando TODAS las reglas de validación del sistema"
  (bind ?resultado (create$))
  
  ;; Validar menu-completo
  (if (not (validar-menu-completo ?menu-completo))
    then (return (create$)))
  
  ;; Extraer información del menú completo
  (bind ?starter-id (nth$ 1 ?menu-completo))
  (bind ?main-id (nth$ 2 ?menu-completo))
  (bind ?dessert-id (nth$ 3 ?menu-completo))
  (bind ?precio-total-sin-alternativa (nth$ 4 ?menu-completo))
  
  ;; Obtener contexto actual
  (bind ?ctx-facts (find-all-facts ((?c contexto)) TRUE))
  (if (= (length$ ?ctx-facts) 0)
    then (return (create$)))
  (bind ?ctx (nth$ 1 ?ctx-facts))
  (bind ?temporada (fact-slot-value ?ctx temporada))
  (bind ?tipo-evento (fact-slot-value ?ctx tipo-evento))
  (bind ?precio-min (fact-slot-value ?ctx precio-min))
  (bind ?precio-max (fact-slot-value ?ctx precio-max))
  
  ;; Definir rangos aceptables de precio según el tipo de plato
  (bind ?margen-factor
    (switch ?tipo-plato
      (case starter then 0.6)      ;; ±60% para starters (más flexible)
      (case main_course then 0.4)  ;; ±40% para mains
      (case dessert then 0.5)      ;; ±50% para desserts
      (default 0.5)))
  
  (bind ?precio-alt-min (* ?precio-original (- 1 ?margen-factor)))
  (bind ?precio-alt-max (* ?precio-original (+ 1 ?margen-factor)))
  
  ;; Obtener facts de los otros platos del menú
  (bind ?plato-starter (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id ?starter-id))))
  (bind ?plato-main (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id ?main-id))))
  (bind ?plato-dessert (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id ?dessert-id))))
  
  ;; Filtrar alternativas validando TODAS las reglas
  (progn$ (?alt ?alternativas)
    (bind ?alt-precio (fact-slot-value ?alt precio))
    (bind ?alt-temp (fact-slot-value ?alt temperatura))
    (bind ?alt-sabores (fact-slot-value ?alt sabores))
    (bind ?alt-categoria (fact-slot-value ?alt categoria))
    (bind ?alt-cal (fact-slot-value ?alt cal))
    (bind ?alt-complejidad (fact-slot-value ?alt complejidad))
    
    ;; VALIDACIÓN 1: Precio razonable para la alternativa
    (bind ?precio-valido (and (>= ?alt-precio ?precio-alt-min) (<= ?alt-precio ?precio-alt-max)))
    
    ;; VALIDACIÓN 2: Precio total del menú con la alternativa
    (bind ?nuevo-precio-total (- (+ ?precio-total-sin-alternativa ?alt-precio) ?precio-original))
    (bind ?precio-menu-valido (and (>= ?nuevo-precio-total (* ?precio-min 0.7))
                                    (<= ?nuevo-precio-total (* ?precio-max 0.95))))
    
    ;; VALIDACIÓN 3: Temperatura del starter según temporada (solo para starters)
    (bind ?temp-valida TRUE)
    (if (eq ?tipo-plato starter)
      then (bind ?temp-valida (validar-temperatura-starter ?alt-temp ?temporada)))
    
    ;; VALIDACIÓN 4: Compatibilidad de sabores con el resto del menú
    (bind ?sabores-validos TRUE)
    (if (eq ?tipo-plato starter)
      then
        (bind ?main-sabores (if ?plato-main then (fact-slot-value ?plato-main sabores) else (create$)))
        (bind ?dessert-sabores (if ?plato-dessert then (fact-slot-value ?plato-dessert sabores) else (create$)))
        (bind ?sabores-validos (and (validar-compatibilidad-sabores ?alt-sabores ?main-sabores)
                                     (validar-compatibilidad-sabores ?alt-sabores ?dessert-sabores)))
      else (if (eq ?tipo-plato main_course)
        then
          (bind ?starter-sabores (if ?plato-starter then (fact-slot-value ?plato-starter sabores) else (create$)))
          (bind ?dessert-sabores (if ?plato-dessert then (fact-slot-value ?plato-dessert sabores) else (create$)))
          (bind ?sabores-validos (and (validar-compatibilidad-sabores ?starter-sabores ?alt-sabores)
                                       (validar-compatibilidad-sabores ?alt-sabores ?dessert-sabores)))
        else ;; dessert
          (bind ?starter-sabores (if ?plato-starter then (fact-slot-value ?plato-starter sabores) else (create$)))
          (bind ?main-sabores (if ?plato-main then (fact-slot-value ?plato-main sabores) else (create$)))
          (bind ?sabores-validos (and (validar-compatibilidad-sabores ?starter-sabores ?alt-sabores)
                                       (validar-compatibilidad-sabores ?main-sabores ?alt-sabores)))))
    
    ;; VALIDACIÓN 5: Categorías incompatibles con el resto del menú
    (bind ?categorias-validas TRUE)
    (if (eq ?tipo-plato starter)
      then
        (bind ?main-cat (if ?plato-main then (fact-slot-value ?plato-main categoria) else none))
        (bind ?dessert-cat (if ?plato-dessert then (fact-slot-value ?plato-dessert categoria) else none))
        (bind ?categorias-validas (and (not (categorias-incompatibles ?alt-categoria ?main-cat))
                                        (not (categorias-incompatibles ?alt-categoria ?dessert-cat))))
      else (if (eq ?tipo-plato main_course)
        then
          (bind ?starter-cat (if ?plato-starter then (fact-slot-value ?plato-starter categoria) else none))
          (bind ?dessert-cat (if ?plato-dessert then (fact-slot-value ?plato-dessert categoria) else none))
          (bind ?categorias-validas (and (not (categorias-incompatibles ?starter-cat ?alt-categoria))
                                          (not (categorias-incompatibles ?alt-categoria ?dessert-cat))))
        else ;; dessert
          (bind ?starter-cat (if ?plato-starter then (fact-slot-value ?plato-starter categoria) else none))
          (bind ?main-cat (if ?plato-main then (fact-slot-value ?plato-main categoria) else none))
          (bind ?categorias-validas (and (not (categorias-incompatibles ?starter-cat ?alt-categoria))
                                          (not (categorias-incompatibles ?main-cat ?alt-categoria))))))
    
    ;; VALIDACIÓN 6: Calorías totales según temporada
    (bind ?calorias-validas TRUE)
    (if (or (eq ?tipo-plato starter) (eq ?tipo-plato main_course) (eq ?tipo-plato dessert))
      then
        (bind ?cal-starter (if (eq ?tipo-plato starter) 
                              then ?alt-cal 
                              else (if ?plato-starter then (fact-slot-value ?plato-starter cal) else 0)))
        (bind ?cal-main (if (eq ?tipo-plato main_course)
                           then ?alt-cal
                           else (if ?plato-main then (fact-slot-value ?plato-main cal) else 0)))
        (bind ?cal-dessert (if (eq ?tipo-plato dessert)
                              then ?alt-cal
                              else (if ?plato-dessert then (fact-slot-value ?plato-dessert cal) else 0)))
        (bind ?cal-total (+ ?cal-starter ?cal-main ?cal-dessert))
        (bind ?rango-cal (obtener-rango-calorias ?temporada))
        (bind ?calorias-validas (<= ?cal-total (nth$ 2 ?rango-cal))))
    
    ;; VALIDACIÓN 7: Complejidad según tipo de evento (solo para mains de wedding)
    (bind ?complejidad-valida TRUE)
    (if (and (eq ?tipo-plato main_course) (eq ?tipo-evento wedding))
      then (bind ?complejidad-valida (or (eq ?alt-complejidad high) (eq ?alt-complejidad medium))))
    
    ;; Si cumple TODAS las validaciones, incluir en resultado
    (if (and ?precio-valido ?precio-menu-valido ?temp-valida ?sabores-validos 
             ?categorias-validas ?calorias-validas ?complejidad-valida)
      then (bind ?resultado (create$ ?resultado ?alt))))
  
  (return ?resultado))

(deffunction buscar-alternativas-por-dieta (?plato-id ?tipo-plato ?dietas-soft ?menu-completo)
  "Busca el mínimo número de alternativas que cubran todas las dietas soft y cumplan reglas de validación"
  (if (= (length$ ?dietas-soft) 0)
    then (return (create$)))
  
  ;; Validar menu-completo
  (if (not (validar-menu-completo ?menu-completo))
    then (return (create$)))
  
  (bind ?plato-original (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id ?plato-id))))
  (if (eq ?plato-original FALSE)
    then (return (create$)))
  
  (bind ?plato-dietas (fact-slot-value ?plato-original dietas))
  (bind ?precio-original (fact-slot-value ?plato-original precio))
  
  ;; Encontrar qué dietas NO cumple el plato original
  (bind ?dietas-faltantes (create$))
  (progn$ (?dieta ?dietas-soft)
    (if (not (member$ ?dieta ?plato-dietas))
      then (bind ?dietas-faltantes (create$ ?dietas-faltantes ?dieta))))
  
  ;; Si no faltan dietas, no hay alternativas necesarias
  (if (= (length$ ?dietas-faltantes) 0)
    then (return (create$)))
  
  ;; Obtener todos los platos candidatos alternativos
  (bind ?alternativas-todas (find-all-facts ((?p plato-candidato)) 
                        (and (eq ?p:tipo ?tipo-plato)
                             (neq ?p:id ?plato-id))))
  
  ;; Filtrar aplicando TODAS las reglas de validación (sabores, categorías, proporciones, etc.)
  (bind ?alternativas (filtrar-alternativas-validas ?alternativas-todas ?precio-original ?tipo-plato ?menu-completo))
  
  ;; Si no quedan alternativas después del filtro, no retornar nada (no compromet er calidad)
  (if (= (length$ ?alternativas) 0)
    then (return (create$)))
  
  ;; PASO 1: Intentar encontrar UNA alternativa que cumpla TODAS las dietas faltantes
  (bind ?mejor-alternativa-completa FALSE)
  (bind ?mejor-precio-completa 999999)
  (bind ?mejor-diff-precio 999999)
  
  (progn$ (?alt ?alternativas)
    (bind ?alt-dietas (fact-slot-value ?alt dietas))
    (bind ?cumple-todas TRUE)
    
    ;; Verificar si cumple todas las dietas faltantes
    (progn$ (?dieta ?dietas-faltantes)
      (if (not (member$ ?dieta ?alt-dietas))
        then (bind ?cumple-todas FALSE)))
    
    (if ?cumple-todas
      then
        (bind ?alt-precio (fact-slot-value ?alt precio))
        (bind ?diff-precio (abs (- ?alt-precio ?precio-original)))
        ;; Preferir alternativas con precio similar al original
        (if (or (< ?diff-precio ?mejor-diff-precio)
                (and (= ?diff-precio ?mejor-diff-precio) (< ?alt-precio ?mejor-precio-completa)))
          then
            (bind ?mejor-alternativa-completa ?alt)
            (bind ?mejor-precio-completa ?alt-precio)
            (bind ?mejor-diff-precio ?diff-precio))))
  
  ;; Si encontramos una alternativa que cumple TODAS, retornarla
  (if (neq ?mejor-alternativa-completa FALSE)
    then
      (bind ?alt-nombre (fact-slot-value ?mejor-alternativa-completa nombre))
      (bind ?alt-precio (fact-slot-value ?mejor-alternativa-completa precio))
      (bind ?etiqueta (implode$ ?dietas-faltantes))
      (return (create$ ?etiqueta ?alt-nombre ?alt-precio)))
  
  ;; PASO 2: Si no hay una alternativa completa, buscar la combinación mínima
  ;; Encontrar alternativas que cumplan al menos una dieta
  ;; Usar listas paralelas para evitar problemas de aplanamiento
  (bind ?alt-nombres (create$))
  (bind ?alt-precios (create$))
  (bind ?alt-dietas-list (create$))  ; Almacenar índices de inicio/fin
  (bind ?todas-dietas-cumplidas (create$))
  
  (progn$ (?alt ?alternativas)
    (bind ?alt-dietas (fact-slot-value ?alt dietas))
    (bind ?alt-nombre (fact-slot-value ?alt nombre))
    (bind ?alt-precio (fact-slot-value ?alt precio))
    (bind ?dietas-cumplidas (create$))
    
    ;; Ver qué dietas faltantes cumple esta alternativa
    (progn$ (?dieta ?dietas-faltantes)
      (if (member$ ?dieta ?alt-dietas)
        then (bind ?dietas-cumplidas (create$ ?dietas-cumplidas ?dieta))))
    
    ;; Si cumple al menos una dieta, guardarla
    (if (> (length$ ?dietas-cumplidas) 0)
      then
        (bind ?alt-nombres (create$ ?alt-nombres ?alt-nombre))
        (bind ?alt-precios (create$ ?alt-precios ?alt-precio))
        (bind ?inicio (+ (length$ ?todas-dietas-cumplidas) 1))
        (bind ?todas-dietas-cumplidas (create$ ?todas-dietas-cumplidas ?dietas-cumplidas))
        (bind ?fin (length$ ?todas-dietas-cumplidas))
        (bind ?alt-dietas-list (create$ ?alt-dietas-list ?inicio ?fin))))
  
  ;; Usar algoritmo greedy: seleccionar alternativas que cubran más dietas
  ;; y que tengan precios similares al original
  (bind ?resultado (create$))
  (bind ?dietas-cubiertas (create$))
  (bind ?num-alts (length$ ?alt-nombres))
  
  (while (and (< (length$ ?dietas-cubiertas) (length$ ?dietas-faltantes)) (> ?num-alts 0))
    (bind ?mejor-nombre FALSE)
    (bind ?mejor-count 0)
    (bind ?mejor-diff-precio 999999)
    (bind ?mejor-idx 0)
    (bind ?mejor-dietas (create$))
    
    ;; Buscar la alternativa que cubra más dietas no cubiertas
    (bind ?idx 1)
    (while (<= ?idx ?num-alts)
      (bind ?nombre (nth$ ?idx ?alt-nombres))
      (bind ?precio (nth$ ?idx ?alt-precios))
      
      ;; Obtener las dietas de esta alternativa
      (bind ?inicio (nth$ (+ (* (- ?idx 1) 2) 1) ?alt-dietas-list))
      (bind ?fin (nth$ (+ (* (- ?idx 1) 2) 2) ?alt-dietas-list))
      (bind ?dietas (subseq$ ?todas-dietas-cumplidas ?inicio ?fin))
      
      ;; Contar cuántas dietas nuevas cubre
      (bind ?nuevas-count 0)
      (progn$ (?d ?dietas)
        (if (not (member$ ?d ?dietas-cubiertas))
          then (bind ?nuevas-count (+ ?nuevas-count 1))))
      
      ;; Calcular diferencia de precio con el original
      (bind ?diff-precio (abs (- ?precio ?precio-original)))
      
      ;; Priorizar: 1- más dietas cubiertas, 2- precio similar al original
      (if (or (> ?nuevas-count ?mejor-count)
              (and (= ?nuevas-count ?mejor-count) (< ?diff-precio ?mejor-diff-precio)))
        then
          (bind ?mejor-nombre ?nombre)
          (bind ?mejor-precio ?precio)
          (bind ?mejor-dietas ?dietas)
          (bind ?mejor-count ?nuevas-count)
          (bind ?mejor-diff-precio ?diff-precio)
          (bind ?mejor-idx ?idx))
      
      (bind ?idx (+ ?idx 1)))
    
    ;; Si no encontramos ninguna opción que cubra nuevas dietas, salir
    (if (= ?mejor-count 0)
      then (break))
    
    ;; Añadir dietas cubiertas por esta alternativa
    (bind ?dietas-nuevas (create$))
    (progn$ (?d ?mejor-dietas)
      (if (not (member$ ?d ?dietas-cubiertas))
        then
          (bind ?dietas-cubiertas (create$ ?dietas-cubiertas ?d))
          (bind ?dietas-nuevas (create$ ?dietas-nuevas ?d))))
    
    ;; Añadir al resultado
    (bind ?etiqueta (implode$ ?dietas-nuevas))
    (bind ?resultado (create$ ?resultado ?etiqueta ?mejor-nombre ?mejor-precio))
    
    ;; Eliminar esta alternativa de las listas
    (bind ?alt-nombres (delete$ ?alt-nombres ?mejor-idx ?mejor-idx))
    (bind ?alt-precios (delete$ ?alt-precios ?mejor-idx ?mejor-idx))
    ;; También ajustar alt-dietas-list (complicado, mejor decrementar num-alts)
    (bind ?num-alts (- ?num-alts 1)))
  
  (return ?resultado))

(deffunction buscar-alternativas-por-ingrediente (?plato-id ?tipo-plato ?ingredientes-soft ?menu-completo)
  "Busca el mínimo número de alternativas que eviten ingredientes soft y cumplan reglas de validación"
  (if (= (length$ ?ingredientes-soft) 0)
    then (return (create$)))
  
  ;; Validar menu-completo
  (if (not (validar-menu-completo ?menu-completo))
    then (return (create$)))
  
  (bind ?plato-original (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id ?plato-id))))
  (if (eq ?plato-original FALSE)
    then (return (create$)))
  
  (bind ?plato-ingredientes (fact-slot-value ?plato-original ingredientes))
  (bind ?precio-original (fact-slot-value ?plato-original precio))
  
  ;; Encontrar qué ingredientes prohibidos TIENE el plato original
  (bind ?ingredientes-problematicos (create$))
  (progn$ (?ing ?ingredientes-soft)
    (if (member$ ?ing ?plato-ingredientes)
      then (bind ?ingredientes-problematicos (create$ ?ingredientes-problematicos ?ing))))
  
  ;; Si no tiene ingredientes problemáticos, no hay alternativas necesarias
  (if (= (length$ ?ingredientes-problematicos) 0)
    then (return (create$)))
  
  ;; Obtener todos los platos candidatos alternativos
  (bind ?alternativas-todas (find-all-facts ((?p plato-candidato)) 
                        (and (eq ?p:tipo ?tipo-plato)
                             (neq ?p:id ?plato-id))))
  
  ;; Filtrar aplicando TODAS las reglas de validación (sabores, categorías, proporciones, etc.)
  (bind ?alternativas (filtrar-alternativas-validas ?alternativas-todas ?precio-original ?tipo-plato ?menu-completo))
  
  ;; Si no quedan alternativas después del filtro, no retornar nada (no comprometer calidad)
  (if (= (length$ ?alternativas) 0)
    then (return (create$)))
  
  ;; PASO 1: Intentar encontrar UNA alternativa que NO tenga NINGUNO de los ingredientes problemáticos
  (bind ?mejor-alternativa-completa FALSE)
  (bind ?mejor-precio-completa 999999)
  (bind ?mejor-diff-precio 999999)
  
  (progn$ (?alt ?alternativas)
    (bind ?alt-ingredientes (fact-slot-value ?alt ingredientes))
    (bind ?no-tiene-problematicos TRUE)
    
    ;; Verificar si NO tiene ninguno de los ingredientes problemáticos
    (progn$ (?ing ?ingredientes-problematicos)
      (if (member$ ?ing ?alt-ingredientes)
        then (bind ?no-tiene-problematicos FALSE)))
    
    (if ?no-tiene-problematicos
      then
        (bind ?alt-precio (fact-slot-value ?alt precio))
        (bind ?diff-precio (abs (- ?alt-precio ?precio-original)))
        ;; Preferir alternativas con precio similar al original
        (if (or (< ?diff-precio ?mejor-diff-precio)
                (and (= ?diff-precio ?mejor-diff-precio) (< ?alt-precio ?mejor-precio-completa)))
          then
            (bind ?mejor-alternativa-completa ?alt)
            (bind ?mejor-precio-completa ?alt-precio)
            (bind ?mejor-diff-precio ?diff-precio))))
  
  ;; Si encontramos una alternativa que evita TODOS los ingredientes, retornarla
  (if (neq ?mejor-alternativa-completa FALSE)
    then
      (bind ?alt-nombre (fact-slot-value ?mejor-alternativa-completa nombre))
      (bind ?alt-precio (fact-slot-value ?mejor-alternativa-completa precio))
      (bind ?etiqueta (str-cat "without-" (implode$ ?ingredientes-problematicos)))
      (return (create$ ?etiqueta ?alt-nombre ?alt-precio)))
  
  ;; PASO 2: Si no hay una alternativa completa, buscar las que eviten al menos algún ingrediente
  (bind ?alternativas-con-info (create$))
  
  (progn$ (?alt ?alternativas)
    (bind ?alt-ingredientes (fact-slot-value ?alt ingredientes))
    (bind ?alt-nombre (fact-slot-value ?alt nombre))
    (bind ?alt-precio (fact-slot-value ?alt precio))
    (bind ?ingredientes-evitados (create$))
    
    ;; Ver qué ingredientes problemáticos EVITA esta alternativa
    (progn$ (?ing ?ingredientes-problematicos)
      (if (not (member$ ?ing ?alt-ingredientes))
        then (bind ?ingredientes-evitados (create$ ?ingredientes-evitados ?ing))))
    
    ;; Si evita al menos un ingrediente, guardarla
    (if (> (length$ ?ingredientes-evitados) 0)
      then (bind ?alternativas-con-info (create$ ?alternativas-con-info 
                                                  (create$ ?alt-nombre ?alt-precio ?ingredientes-evitados)))))
  
  ;; Si no encontramos alternativas, retornar vacío
  (if (= (length$ ?alternativas-con-info) 0)
    then (return (create$)))
  
  ;; Seleccionar las mejores alternativas minimizando la cantidad
  ;; y que tengan precios similares al original
  (bind ?resultado (create$))
  (bind ?ingredientes-evitados-total (create$))
  
  (while (< (length$ ?ingredientes-evitados-total) (length$ ?ingredientes-problematicos))
    (bind ?mejor-opcion FALSE)
    (bind ?mejor-count 0)
    (bind ?mejor-diff-precio 999999)
    (bind ?mejor-idx 0)
    
    ;; Buscar la alternativa que evite más ingredientes aún no evitados
    (bind ?idx 1)
    (while (<= ?idx (length$ ?alternativas-con-info))
      (bind ?info (nth$ ?idx ?alternativas-con-info))
      (bind ?nombre (nth$ 1 ?info))
      (bind ?precio (nth$ 2 ?info))
      (bind ?ingredientes (nth$ 3 ?info))
      
      ;; Contar cuántos ingredientes nuevos evita
      (bind ?nuevos-count 0)
      (progn$ (?ing ?ingredientes)
        (if (not (member$ ?ing ?ingredientes-evitados-total))
          then (bind ?nuevos-count (+ ?nuevos-count 1))))
      
      ;; Calcular diferencia de precio con el original
      (bind ?diff-precio (abs (- ?precio ?precio-original)))
      
      ;; Priorizar: 1- más ingredientes evitados, 2- precio similar al original
      (if (or (> ?nuevos-count ?mejor-count)
              (and (= ?nuevos-count ?mejor-count) (< ?diff-precio ?mejor-diff-precio)))
        then
          (bind ?mejor-opcion ?info)
          (bind ?mejor-count ?nuevos-count)
          (bind ?mejor-diff-precio ?diff-precio)
          (bind ?mejor-idx ?idx))
      
      (bind ?idx (+ ?idx 1)))
    
    ;; Si no encontramos ninguna opción que evite nuevos ingredientes, salir
    (if (= ?mejor-count 0)
      then (break))
    
    ;; Agregar la mejor opción
    (bind ?nombre (nth$ 1 ?mejor-opcion))
    (bind ?precio (nth$ 2 ?mejor-opcion))
    (bind ?ingredientes (nth$ 3 ?mejor-opcion))
    
    ;; Añadir ingredientes evitados por esta alternativa
    (bind ?ingredientes-nuevos (create$))
    (progn$ (?ing ?ingredientes)
      (if (not (member$ ?ing ?ingredientes-evitados-total))
        then
          (bind ?ingredientes-evitados-total (create$ ?ingredientes-evitados-total ?ing))
          (bind ?ingredientes-nuevos (create$ ?ingredientes-nuevos ?ing))))
    
    ;; Añadir al resultado
    (bind ?etiqueta (str-cat "without-" (implode$ ?ingredientes-nuevos)))
    (bind ?resultado (create$ ?resultado ?etiqueta ?nombre ?precio))
    
    ;; Eliminar esta alternativa de la lista
    (bind ?alternativas-con-info (delete$ ?alternativas-con-info ?mejor-idx ?mejor-idx)))
  
  (return ?resultado))

(deffunction obtener-restricciones-incumplidas (?plato-id ?dietas-soft ?ingredientes-soft)
  "Retorna una lista de restricciones soft que el plato NO cumple"
  (bind ?plato (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id ?plato-id))))
  (if (eq ?plato FALSE)
    then (return (create$)))
  
  (bind ?plato-dietas (fact-slot-value ?plato dietas))
  (bind ?plato-ingredientes (fact-slot-value ?plato ingredientes))
  (bind ?incumplidas (create$))
  
  ;; Verificar dietas soft no cumplidas
  (progn$ (?dieta ?dietas-soft)
    (if (not (member$ ?dieta ?plato-dietas))
      then (bind ?incumplidas (create$ ?incumplidas ?dieta))))
  
  ;; Verificar ingredientes soft presentes
  (progn$ (?ing ?ingredientes-soft)
    (if (member$ ?ing ?plato-ingredientes)
      then (bind ?incumplidas (create$ ?incumplidas (sym-cat "has-" ?ing)))))
  
  (return ?incumplidas))

(deffunction obtener-restricciones-cumplidas (?plato-id ?dietas-soft ?ingredientes-soft)
  "Retorna una lista de restricciones soft que el plato SÍ cumple"
  (bind ?plato (nth$ 1 (find-all-facts ((?p plato-candidato)) (eq ?p:id ?plato-id))))
  (if (eq ?plato FALSE)
    then (return (create$)))
  
  (bind ?plato-dietas (fact-slot-value ?plato dietas))
  (bind ?plato-ingredientes (fact-slot-value ?plato ingredientes))
  (bind ?cumplidas (create$))
  
  ;; Verificar dietas soft cumplidas
  (progn$ (?dieta ?dietas-soft)
    (if (member$ ?dieta ?plato-dietas)
      then (bind ?cumplidas (create$ ?cumplidas ?dieta))))
  
  ;; Verificar ingredientes soft NO presentes
  (progn$ (?ing ?ingredientes-soft)
    (if (not (member$ ?ing ?plato-ingredientes))
      then (bind ?cumplidas (create$ ?cumplidas (sym-cat "no-" ?ing)))))
  
  (return ?cumplidas))

(deffunction formatear-restricciones (?restricciones)
  "Formatea la lista de restricciones incumplidas para mostrar"
  (if (= (length$ ?restricciones) 0)
    then (return ""))
  
  (bind ?texto "")
  (progn$ (?r ?restricciones)
    (bind ?str (str-cat ?r))
    ;; Si empieza con "has-", formatear como "contains X"
    (if (str-index "has-" ?str)
      then
        (bind ?ing (sub-string 5 (str-length ?str) ?str))
        (bind ?texto (str-cat ?texto (if (> (str-length ?texto) 0) then ", " else "") "contains " ?ing))
      else
        (bind ?texto (str-cat ?texto (if (> (str-length ?texto) 0) then ", " else "") "not " ?str))))
  
  (return ?texto))

(deffunction formatear-restricciones-cumplidas (?restricciones)
  "Formatea la lista de restricciones cumplidas para mostrar"
  (if (= (length$ ?restricciones) 0)
    then (return ""))
  
  (bind ?texto "")
  (progn$ (?r ?restricciones)
    (bind ?str (str-cat ?r))
    ;; Si empieza con "no-", formatear como "no X"
    (if (str-index "no-" ?str)
      then
        (bind ?ing (sub-string 4 (str-length ?str) ?str))
        (bind ?texto (str-cat ?texto (if (> (str-length ?texto) 0) then ", " else "") "no " ?ing))
      else
        (bind ?texto (str-cat ?texto (if (> (str-length ?texto) 0) then ", " else "") ?str))))
  
  (return ?texto))

(deffunction imprimir-alternativas-soft (?alternativas)
  "Imprime las alternativas soft en formato legible"
  (if (= (length$ ?alternativas) 0)
    then (return))
  
  ;; Las alternativas vienen en tríadas: dieta nombre precio
  (bind ?i 1)
  (while (<= ?i (length$ ?alternativas))
    (bind ?dieta (nth$ ?i ?alternativas))
    (bind ?nombre (nth$ (+ ?i 1) ?alternativas))
    (bind ?precio (nth$ (+ ?i 2) ?alternativas))
    (printout t "   ↳ " ?dieta " option: " ?nombre " (" ?precio " €)" crlf)
    (bind ?i (+ ?i 3))))
