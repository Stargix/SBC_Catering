;; TEST 5: Congreso de verano, presupuesto medio-alto, múltiples restricciones soft
;; Características: congress, summer, 70 invitados, 50-80€, vino general, restricciones soft variadas

(deffunction cargar-solicitud ()
  (bind ?id test5-congress-summer)
  
  (make-instance ?id of solicitud
    (id ?id)
    (tipo-evento congress)
    (temporada summer)
    (estilo cualquiera)
    (comensales 70)
    (precio-min 50.0)
    (precio-max 80.0)
    (vino si)
    (vinos-por-plato no)
    (bebida-general indistinto)
    (dietas-obligatorias (create$))
    (dietas-soft (create$ vegetarian gluten-free))
    (restricciones-ingredientes (create$ nuts))
    (restricciones-ingredientes-soft (create$ onion pepper))
    (mostrar-explicacion si)
    (opciones-por-categoria 1)
    (estado pendiente))
  
  (printout t "[Data] Test 5: Congress Summer - Loaded successfully!" crlf))
