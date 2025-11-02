;; TEST 3: Comida familiar de primavera, presupuesto bajo, sin restricciones
;; Características: familiar, spring, 20 invitados, 25-60€, vino general, sin restricciones

(deffunction cargar-solicitud ()
  (bind ?id test3-familiar-spring)
  
  (make-instance ?id of solicitud
    (id ?id)
    (tipo-evento familiar)
    (temporada spring)
    (estilo cualquiera)
    (comensales 20)
    (precio-min 25.0)
    (precio-max 60.0)
    (vino si)
    (vinos-por-plato si)
    (bebida-general indistinto)
    (dietas-obligatorias (create$))
    (dietas-soft (create$ fish-free))
    (restricciones-ingredientes (create$))
    (restricciones-ingredientes-soft (create$))
    (mostrar-explicacion si)
    (opciones-por-categoria 1)
    (estado pendiente))
  
  (printout t "[Data] Test 3: Familiar Spring - Loaded successfully!" crlf))
