// =============================================================
//  Proyecto Corto 1 - Parte 2
//  Ordenamiento por burbuja (Bubble Sort) de un arreglo de 5 términos
//
//  Se escribe en estilo "bare-metal" (sin iostream ni librerías del
//  sistema) para que el código máquina RISC-V generado sea pequeño,
//  legible en el desensamblado y se pueda cargar también en Ripes.
// =============================================================

#include <stdint.h>

#define N 5

// Arreglo global: así queda en la sección .data y se puede ver
// en memoria antes y después de ordenar.
int32_t arreglo[N] = {29, -4, 17, 3, 8};

// Intercambia dos elementos
static inline void intercambiar(int32_t &a, int32_t &b)
{
    int32_t temp = a;
    a = b;
    b = temp;
}

// Ordenamiento por burbuja (ascendente).
// Incluye la optimización de terminar antes si en una pasada
// no hubo ningún intercambio (el arreglo ya está ordenado).
void bubbleSort(int32_t datos[], int n)
{
    for (int i = 0; i < n - 1; i++) {
        bool hubo_cambio = false;
        // Tras cada pasada, el mayor elemento queda al final,
        // por eso el rango interno se reduce en i.
        for (int j = 0; j < n - 1 - i; j++) {
            if (datos[j] > datos[j + 1]) {
                intercambiar(datos[j], datos[j + 1]);
                hubo_cambio = true;
            }
        }
        if (!hubo_cambio) {
            break;
        }
    }
}

int main()
{
    bubbleSort(arreglo, N);
    // Resultado esperado en memoria: {-4, 3, 8, 17, 29}
    return 0;
}

// -------------------------------------------------------------
//  Punto de entrada bare-metal.
//  Al no enlazar la librería estándar (crt0), definimos _start:
//  llama a main() y luego se queda en un ciclo infinito.
// -------------------------------------------------------------
extern "C" void _start()
{
    main();
    while (true) {
        // fin del programa
    }
}
