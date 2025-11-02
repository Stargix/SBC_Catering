;; TEST 1: Boda de verano, presupuesto alto, vinos por plato
;; Características: wedding, summer, 50 invitados, 80-150€, vinos por plato, vegetariano soft

(deffunction cargar-solicitud ()
  (bind ?id test1-wedding-summer)
  
  (make-instance ?id of solicitud
    (id ?id)
    (tipo-evento wedding)
    (temporada summer)
    (estilo cualquiera)
    (comensales 50)
    (precio-min 80.0)
    (precio-max 150.0)
    (vino si)
    (vinos-por-plato si)
    (bebida-general indistinto)
    (dietas-obligatorias (create$))
    (dietas-soft (create$ vegetarian))
    (restricciones-ingredientes (create$))
    (restricciones-ingredientes-soft (create$ garlic))
    (mostrar-explicacion si)
    (opciones-por-categoria 1)
    (estado pendiente))
  
  (printout t "[Data] Test 1: Wedding Summer - Loaded successfully!" crlf))
