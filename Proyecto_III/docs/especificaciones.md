# Especificación funcional - Procesador RV32I con microarquitectura multiciclo segmentada (pipeline)

## Descripción general
Este documento describe el diseño e implementación de un procesador basado en la arquitectura de conjunto de instrucciones RISC-V de 32 bits, específicamente en el estándar RV32I. El proyecto será desarrollado utilizando SystemVerilog y seguirá un enfoque de diseño modular, en el cual cada módulo constituye un bloque funcional independiente que puede integrarse con otros para conformar componentes de mayor complejidad.

Esta documentación presenta una descripción inicial de la arquitectura y el funcionamiento general del procesador. Asimismo, servirá como punto de partida para un documento técnico más detallado, que se ampliará y actualizará progresivamente para incluir las decisiones de diseño, la descripción de los módulos internos y los detalles correspondientes a su implementación.

## Características
- Este es un procesador multiciclo con pipeline.
- La arquitectura escogida es RV32I.
- El banco de registros tendrá un tamaño de 32 registros de 32 bits, según lo define la arquitectura.
- El proyecto tendrá la memoria de datos y la memoria de isntrucciones separadas.
- El proyecto seguirá el flujo de instrucciones típico: Instruction Fetch, Instruction Decode, Execution, Memory y Write-Back.
- Las instrucciones Fence, Pause, Ecall, Ebreak no serán implentadas.
- Se utilizará un enfoque modular para la siguiente arquitectura base.

## Arquitectura

La implementación del procesador seguirá un enfoque modular y jerárquico, organizado en los siguientes niveles:

1. **Nivel superior (Top Module):** un único módulo que contiene e integra todos los componentes del procesador. Sus entradas y salidas externas incluirán las señales genéricas de reloj (`clk`) y reinicio (`rst`).

2. **Segundo nivel (Pipeline):** comprende la interconexión de cinco instancias de módulos, donde cada módulo representa una de las etapas del ciclo de instrucción: IF (Instruction Fetch), ID (Instruction Decode), EX (Execute), MEM (Memory Access) y WB (Write Back). Asimismo, se incorporarán cuatro registros de segmentación (pipeline registers), encargados de almacenar y transferir la información entre las etapas: IF/ID, ID/EX, EX/MEM y MEM/WB.

3. **Tercer nivel (Módulos funcionales):** comprende los elementos correspondientes a cada etapa del pipeline, así como las unidades auxiliares encargadas del control y la gestión de riesgos del procesador.

   - **Etapa IF (Instruction Fetch):** contiene el registro PC, la memoria de instrucciones, un sumador para calcular la dirección PC+4 y un multiplexor 2:1 para seleccionar el siguiente valor del PC entre PC+4 y una dirección de salto o bifurcación. Esta etapa también estará conectada a la unidad de predicción de saltos (Branch Prediction Unit), encargada de proporcionar la dirección prevista para la siguiente instrucción.

   - **Etapa ID (Instruction Decode):** contiene el banco de registros (Register File), el generador de inmediatos (ImmGen) y el decodificador principal de control (Control Unit), encargado de generar las señales de control necesarias para la ejecución de las instrucciones.

   - **Etapa EX (Execute):** contiene la unidad aritmético-lógica (ALU), la unidad de control de la ALU (ALU Control Unit), un multiplexor 2:1 para seleccionar el segundo operando de la ALU entre el dato proveniente del banco de registros y el valor inmediato, un sumador para calcular las direcciones de salto y bifurcación, y los multiplexores necesarios para seleccionar los operandos de la ALU mediante los mecanismos de adelantamiento.

   - **Etapa MEM (Memory Access):** contiene la memoria de datos y la lógica de control necesaria para realizar las operaciones de lectura y escritura.

   - **Etapa WB (Write Back):** contiene un multiplexor 2:1 para seleccionar el dato que será escrito en el banco de registros, entre el resultado proveniente de la ALU y el dato obtenido de la memoria de datos.

   - **Unidad de detección de riesgos (Hazard Detection Unit):** encargada de identificar las dependencias y los riesgos de datos y control que puedan afectar la ejecución correcta de las instrucciones. Generará las señales necesarias para detener el avance de determinadas etapas (stall) e insertar burbujas en el pipeline (flush) cuando sea necesario.

   - **Unidad de adelantamiento (Forwarding Unit):** encargada de identificar las dependencias de datos que pueden resolverse mediante el adelantamiento de resultados desde los registros EX/MEM y MEM/WB hacia las entradas de la ALU, evitando ciclos de espera innecesarios. Controlará los multiplexores de selección de operandos correspondientes.

   - **Unidad de predicción de saltos (Branch Prediction Unit):** encargada de predecir el resultado de las instrucciones de bifurcación para anticipar la dirección de la siguiente instrucción que debe obtenerse. También participará en el manejo de predicciones incorrectas, permitiendo corregir el flujo de ejecución y limpiar las instrucciones que no deben ejecutarse.

4. **Cuarto nivel (Componentes individuales):** corresponde a la implementación interna de cada uno de los elementos mencionados en los niveles anteriores. Se definirán individualmente sus entradas, salidas, señales de control y comportamiento funcional. Entre estos componentes se incluyen los registros, multiplexores, sumadores, memorias, ALU, banco de registros, generador de inmediatos y las unidades de control.