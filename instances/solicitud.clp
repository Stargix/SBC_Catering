(deffunction cargar-solicitud ()
  ;; Generate a unique instance name (e.g., solicitud-1, solicitud-2, etc.)
  (bind ?id (gensym*)) ; gensym* creates a unique symbol like gen1, gen2, etc.

  ;; Question 1: Type of event
  (printout t "What type of event are you planning? (e.g., wedding, familiar, congress, corporate, christening, communion) ")
  (bind ?tipo-evento (read))

  ;; Question 2: Season
  (printout t "In which season or time of year will the event take place? (e.g., spring, summer, autumn, winter) ")
  (bind ?temporada (read))

  ;; Question 3: Number of guests
  (printout t "How many guests will be attending the event? (Enter a number) ")
  (bind ?comensales (read))
  ;; Validate that comensales is a number
  (while (not (integerp ?comensales))
    (printout t "Please enter a valid number for the number of guests: ")
    (bind ?comensales (read)))

  ;; Question 4: Minimum budget
  (printout t "What’s the minimum budget per menu? (Enter a number, e.g., 0) ")
  (bind ?precio-min (read))
  ;; Validate that precio-min is a non-negative number
  (while (or (not (numberp ?precio-min)) (< ?precio-min 0.0))
    (printout t "Please enter a valid non-negative number for the minimum budget: ")
    (bind ?precio-min (read)))
  ;; Convert to float
  (bind ?precio-min (float ?precio-min))

  ;; Question 5: Maximum budget
  (printout t "What’s the maximum budget per menu? (Enter a number greater than or equal to " ?precio-min ") ")
  (bind ?precio-max (read))
  ;; Validate that precio-max is a number and >= precio-min
  (while (or (not (numberp ?precio-max)) (< (float ?precio-max) ?precio-min))
    (printout t "Please enter a valid number for the maximum budget (must be >= " ?precio-min "): ")
    (bind ?precio-max (read)))
  ;; Convert to float
  (bind ?precio-max (float ?precio-max))

  ;; Question 6: Alcoholic beverages
  (printout t "Would you like to include alcoholic beverages on the event? (si/no) ")
  (bind ?vino (read))
  ;; Validate vino input
  (while (not (member$ ?vino (create$ si no)))
    (printout t "Please enter 'si' or 'no': ")
    (bind ?vino (read)))

  ;; Question 7: Wine pairing (only if vino is 'si')
  (bind ?vinos-por-plato no) ; Default to 'no'
  (if (eq ?vino si) then
    (printout t "Would you like a suitable wine pairing for each dish? (si/no) ")
    (bind ?vinos-por-plato (read))
    ;; Validate vinos-por-plato input
    (while (not (member$ ?vinos-por-plato (create$ si no)))
      (printout t "Please enter 'si' or 'no': ")
      (bind ?vinos-por-plato (read))))

  ;; Question 8: Dietary restrictions
  (printout t "Do any of your guests have dietary restrictions? (Enter a list of restrictions, e.g. vegetarian vegan, or none) ")
  (bind ?dietas-input (explode$ (readline)))
  ;; Convert 'none' to empty list, otherwise use the input list
  (bind ?dietas-obligatorias (if (eq ?dietas-input (create$ none)) then (create$) else ?dietas-input))

  ;; Question 9: Ingredient restrictions
  (printout t "Are there any specific ingredients we should avoid due to allergies? (Enter a list of ingredients, e.g. nuts shellfish, or none) ")
  (bind ?restricciones-input (explode$ (readline)))
  ;; Convert 'none' to empty list, otherwise use the input list
  (bind ?restricciones-ingredientes (if (eq ?restricciones-input (create$ none)) then (create$) else ?restricciones-input))

    ;; Question 10: Soft dietary preferences (optional)
  (printout t "Are there any dietary preferences (not mandatory) we should consider? (e.g. vegetarian gluten-free, or none) ")
  (bind ?dietas-soft-input (explode$ (readline)))
  (bind ?dietas-soft (if (eq ?dietas-soft-input (create$ none)) then (create$) else ?dietas-soft-input))

  ;; Question 11: Soft ingredient restrictions (optional)
  (printout t "Are there any ingredients you'd prefer to avoid (not allergies)? (e.g. onion garlic, or none) ")
  (bind ?restricciones-soft-input (explode$ (readline)))
  (bind ?restricciones-ingredientes-soft (if (eq ?restricciones-soft-input (create$ none)) then (create$) else ?restricciones-soft-input))

  ;; Question 12: Number of options per category
  (printout t "How many menu options would you like to see per price category?")
  (bind ?opciones-por-categoria (read))
  ;; Validate that opciones-por-categoria is a positive integer
  (while (or (not (integerp ?opciones-por-categoria)) (<= ?opciones-por-categoria 0))
    (printout t "Please enter a valid positive number: ")
    (bind ?opciones-por-categoria (read)))

  ;; Question 13: Show explanations
  (printout t "Do you want to see detailed explanations for each menu? (si/no) ")
  (bind ?mostrar-explicacion (read))
  ;; Validate input
  (while (not (member$ ?mostrar-explicacion (create$ si no)))
    (printout t "Please enter 'si' or 'no': ")
    (bind ?mostrar-explicacion (read)))

  ;; Create the instance
  (make-instance ?id of solicitud
    (id ?id)
    (tipo-evento ?tipo-evento)
    (temporada ?temporada)
    (estilo cualquiera)
    (comensales ?comensales)
    (precio-min ?precio-min)
    (precio-max ?precio-max)
    (vino ?vino)
    (vinos-por-plato ?vinos-por-plato)
    (bebida-general indistinto)
    (dietas-obligatorias ?dietas-obligatorias)
    (dietas-soft ?dietas-soft)
    (restricciones-ingredientes ?restricciones-ingredientes)
    (restricciones-ingredientes-soft ?restricciones-ingredientes-soft)
    (mostrar-explicacion ?mostrar-explicacion)
    (opciones-por-categoria ?opciones-por-categoria)
    (estado pendiente))
)