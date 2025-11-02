;; TEST 2: Comunion invernal, presupuesto medio, sin alcohol
;; Características: communion, winter, 60 invitados, 40-70€, sin alcohol, gluten-free obligatorio

(deffunction cargar-solicitud ()
  (bind ?id test2-communion-winter)
  
  (make-instance ?id of solicitud
    (id ?id)
    (tipo-evento communion)
    (temporada winter)
    (estilo cualquiera)
    (comensales 60)
    (precio-min 40.0)
    (precio-max 70.0)
    (vino no)
    (vinos-por-plato no)
    (bebida-general indistinto)
    (dietas-obligatorias (create$ gluten-free))
    (dietas-soft (create$))
    (restricciones-ingredientes (create$ shellfish))
    (restricciones-ingredientes-soft (create$))
    (mostrar-explicacion si)
    (opciones-por-categoria 1)
    (estado pendiente))
  
  (printout t "[Data] Test 2: Corporate Winter - Loaded successfully!" crlf))
