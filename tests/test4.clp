;; TEST 4: Bautizo de otoño, presupuesto medio-bajo, vegan y no-oil
;; Características: christening, autumn, 30 invitados, 25-75€, sin vino, vegan + no-oil obligatorio

(deffunction cargar-solicitud ()
  (bind ?id test4-christening-autumn)
  
  (make-instance ?id of solicitud
    (id ?id)
    (tipo-evento christening)
    (temporada autumn)
    (estilo cualquiera)
    (comensales 30)
    (precio-min 35.0)
    (precio-max 75.0)
    (vino no)
    (vinos-por-plato no)
    (bebida-general indistinto)
    (dietas-obligatorias (create$ vegan no-oil-added))
    (dietas-soft (create$))
    (restricciones-ingredientes (create$ egg))
    (restricciones-ingredientes-soft (create$))
    (mostrar-explicacion si)
    (opciones-por-categoria 1)
    (estado pendiente))
  
  (printout t "[Data] Test 4: Christening Autumn - Loaded successfully!" crlf))
