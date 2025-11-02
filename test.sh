#!/bin/bash
#################################################
# Script de testing para Rico Rico
# Ejecuta 5 tests con diferentes configuraciones
# Solo 1 opción por menú + explicaciones
#################################################

# Crear directorio de resultados si no existe
mkdir -p test_results

echo "========================================="
echo " Rico Rico - Suite de Tests"
echo " Ejecutando 5 tests..."
echo "========================================="
echo ""

# Array de tests
tests=("test1" "test2" "test3" "test4" "test5")

# Ejecutar cada test
for i in "${!tests[@]}"; do
  test_num=$((i + 1))
  test_file="${tests[$i]}"
  
  echo "-------------------------------------------"
  echo "TEST $test_num"
  echo "-------------------------------------------"
  
  output_file="test_results/test${test_num}_output.txt"
  
  # Escribir header con contenido del test
  {
    echo "========================================="
    echo "TEST $test_num - CONFIGURATION"
    echo "========================================="
    echo ""
    
    # Mostrar el contenido del archivo de test
    if [ -f "tests/${test_file}.clp" ]; then
      cat "tests/${test_file}.clp"
    else
      echo "[ERROR] Test file not found: tests/${test_file}.clp"
    fi
    
    echo ""
    echo "========================================="
    echo "EXECUTION OUTPUT"
    echo "========================================="
    echo ""
  } > "$output_file"
  
  # Ejecutar CLIPS y añadir salida al archivo
  clips << EOF >> "$output_file" 2>&1
(clear)
(unwatch all)
(load "modules/main.clp")
(load "modules/conocimiento.clp")
(load "modules/funciones.clp")
(load "modules/modulos.clp")
(reset)
(load "instances/catering_facts.clp")
(load "instances/begudes_facts.clp")
(load "tests/${test_file}.clp")
(cargar-solicitud)
(cargar-bebidas)
(cargar-platos)
(focus Entrada)
(run)
(exit)
EOF
  
  # Mostrar resumen del resultado
  echo "Test completado - Resultados en: $output_file"
  
  # Extraer y mostrar información clave
  echo "Resumen:"
  grep "\[Input\] Active request" "$output_file" || echo "    No input info"
  grep "\[Filtering\]" "$output_file" || echo "    No filtering info"
  grep "\[Validation\].*valid menus" "$output_file" | tail -1 || echo "    No validation info"
  
  echo ""
done

echo "========================================="
echo " Todos los tests completados"
echo " Revisa test_results/ para detalles"
echo "========================================="