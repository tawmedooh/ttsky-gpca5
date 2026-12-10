## How it works

The five-row generalized pipeline cellular array performs multiplication, squaring, square root, and division. The TinyTapeout wrapper shifts in the 30-bit operand word {X, P, B, C, A} three bits per rising clock edge over ten clocks. When shift goes low, the next rising edge captures the 16-bit {F, S} result. Read it over four clocks, with output 0 carrying the most significant bit of each group.

## How to test

Assert reset low before testing. Hold input 0 high while loading data through inputs 1 through 3, then set input 0 low and read outputs 0 through 3. The cocotb test checks that 7 x 5 gives 35, 5 squared gives 25, the square root of 25 gives 5, and 25 divided by 5 gives 5.

## External hardware

None. This project uses RTL and gate-level simulation and generates a SKY130A layout.

## Credits

Generic PipelineArray RTL by Bhupinder Mavi. Serial wrapper and test adapted from the ECE 5960 Assignment 22 reference by Amar Zecevic.
