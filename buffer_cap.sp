* Input Capacitance Characterization for Buffer - Fixed Version
.lib /usr/local/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt

* Supply voltage
Vdd vdd 0 DC 1.8

* Buffer PEX subcircuit
.subckt BUFFER in out vdd Vss
X0 a_15_18# in vdd vdd sky130_fd_pr__pfet_01v8 ad=0.378 pd=3.12 as=0.378 ps=3.12 w=1.26 l=0.15
X1 out a_15_18# Vss Vss sky130_fd_pr__nfet_01v8 ad=0.126 pd=1.44 as=0.126 ps=1.44 w=0.42 l=0.15
X2 out a_15_18# vdd vdd sky130_fd_pr__pfet_01v8 ad=0.378 pd=3.12 as=0.378 ps=3.12 w=1.26 l=0.15
X3 a_15_18# in Vss Vss sky130_fd_pr__nfet_01v8 ad=0.126 pd=1.44 as=0.126 ps=1.44 w=0.42 l=0.15
C0 out vdd 0.12461f
C1 in a_15_18# 0.05634f
C2 vdd a_15_18# 0.22925f
C3 in vdd 0.04886f
C4 out a_15_18# 0.05361f
C5 out Vss 0.17466f
C6 in Vss 0.22793f
C7 vdd Vss 1.38852f
C8 a_15_18# Vss 0.55718f
.ends

* Instantiate buffer
X1 in out vdd 0 BUFFER

* AC voltage source for capacitance measurement
Vin in 0 DC 0.1 AC 1

* AC analysis to measure input capacitance
.ac dec 10 1k 100meg

.control
* Rise capacitance (input biased low)
run
let input_cap_rise = -imag(i(Vin))/(2*PI*frequency)
meas ac rise_cap_val FIND input_cap_rise AT=1e6
let rise_pf = rise_cap_val * 1e12

* Fall capacitance (input biased high)  
alter Vin DC=1.7
run
let input_cap_fall = -imag(i(Vin))/(2*PI*frequency)
meas ac fall_cap_val FIND input_cap_fall AT=1e6
let fall_pf = fall_cap_val * 1e12

* Calculate average
let avg_pf = (rise_pf + fall_pf) / 2

echo "=== INPUT CAPACITANCE RESULTS ==="
echo "Rise Capacitance: " rise_cap_val " F = " rise_pf " pF"
echo "Fall Capacitance: " fall_cap_val " F = " fall_pf " pF" 
echo "Average Capacitance: " avg_pf " pF"

echo ""
echo "=== FOR LIBERTY FILE ==="
echo "Input Pins | Rise Cap (pF) | Fall Cap (pF) | Average Cap (pF)"
echo "A          |" rise_pf "     |" fall_pf "     |" avg_pf
.endc
.end