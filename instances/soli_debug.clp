;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Solicitud de prueba
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(deffunction cargar-solicitud ()
(make-instance demo_evento of solicitud
  (id demo-evento)
  (tipo-evento wedding)
  (temporada summer)
  (estilo cualquiera)
  (comensales 20)
  (precio-min 25.0)
  (precio-max 150.0)
  (vino yes)
  (vinos-por-plato yes)
  (bebida-general indistinto)
  (mostrar-explicacion yes)
  (opciones-por-categoria 1)
  (dietas-obligatorias)
  (dietas-soft vegetarian gluten-free)
  (restricciones-ingredientes-soft oil)
  (restricciones-ingredientes)
  (estado pendiente))

(printout t "[Data] Request loaded successfully!" crlf))