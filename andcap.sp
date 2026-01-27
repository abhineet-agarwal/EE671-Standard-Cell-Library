* and2b_cap_fixed.sp
* Fixed input capacitance testbench using user's PEX (no transistor/cap changes)
.lib /usr/local/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt

* ------------------ USER PEX (VERBATIM) ------------------
X0 a_661_14# a_365_18# vdd vdd sky130_fd_pr__pfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.16 w=0.84 l=0.15
X1 a_661_14# B vdd vdd sky130_fd_pr__pfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.16 w=0.84 l=0.15
X2 a_365_18# A vss vss sky130_fd_pr__nfet_01v8 ad=0.126 pd=1.44 as=0.126 ps=1.29 w=0.42 l=0.15
X3 out a_661_14# vss vss sky130_fd_pr__nfet_01v8 ad=0.126 pd=1.44 as=0.126 ps=1.29 w=0.42 l=0.15
X4 a_365_18# A vdd vdd sky130_fd_pr__pfet_01v8 ad=0.378 pd=3.12 as=0.378 ps=3.24 w=1.26 l=0.15
X5 out a_661_14# vdd vdd sky130_fd_pr__pfet_01v8 ad=0.378 pd=3.12 as=0.378 ps=3.24 w=1.26 l=0.15
X6 a_706_14# a_365_18# a_661_14# vss sky130_fd_pr__nfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.28 w=0.84 l=0.15
X7 a_706_14# B vss vss sky130_fd_pr__nfet_01v8 ad=0.252 pd=2.28 as=0.252 ps=2.58 w=0.84 l=0.15
C0 B a_661_14# 0.08378f
C1 a_706_14# A 0
C2 vdd a_365_18# 0.18927f
C3 a_706_14# a_661_14# 0.14829f
C4 out a_661_14# 0.05236f
C5 B vdd 0.04561f
C6 vdd a_706_14# 0.07573f
C7 B a_365_18# 0.00598f
C8 a_706_14# a_365_18# 0.00568f
C9 vdd out 0.1159f
C10 a_365_18# out 0
C11 B a_706_14# 0.01463f
C12 A a_661_14# 0
C13 B out 0
C14 a_706_14# out 0
C15 vdd A 0.04887f
C16 vdd a_661_14# 0.26872f
C17 A a_365_18# 0.05424f
C18 a_365_18# a_661_14# 0.05568f
C19 out vss 0.14961f
C20 B vss 0.24799f
C21 A vss 0.23046f
C22 vdd vss 2.27435f
C23 a_706_14# vss 0.56595f
C24 a_661_14# vss 0.84651f
C25 a_365_18# vss 0.5727f
* ------------------ END USER PEX ------------------

* Supplies
Vdd vdd 0 DC 1.8
Vss vss 0 DC 0

* ---------- small fixes: provide DC path for floating internal nets ----------
* These are very large resistors so DC path exists but they don't affect AC/timing materially
Rsh_a661 a_661_14# 0 1e9
Rsh_a365 a_365_18# 0 1e9
Rsh_a706 a_706_14# 0 1e9

* Tie unused nodes explicitly if you want (not required): e.g. netlist uses node names 'A','B','out'
* Default: hold the non-measured input low (change to 1.8 if you prefer hold-high)
Vb_const B 0 DC 0
Va_const A 0 DC 0

* AC source to measure A. Reference to ground (0) is safest.
VinA A 0 DC 0.1 AC 1

* AC sweep (we use 1 MHz measurement point)
.ac dec 10 1k 100meg

.control
run

* compute input capacitance from imaginary current of VinA (at 1 MHz)
let input_cap_A_rise = -imag(i(VinA))/(2*PI*frequency)
meas ac A_rise_cap FIND input_cap_A_rise AT=1e6
let A_rise_pf = A_rise_cap * 1e12

* bias input high -> fall
alter VinA dc=1.7
run
let input_cap_A_fall = -imag(i(VinA))/(2*PI*frequency)
meas ac A_fall_cap FIND input_cap_A_fall AT=1e6
let A_fall_pf = A_fall_cap * 1e12

let A_avg_pf = (A_rise_pf + A_fall_pf)/2

echo "=== INPUT CAPACITANCE: PIN A ==="
echo "A rise (pF): " A_rise_pf
echo "A fall (pF): " A_fall_pf
echo "A avg  (pF): " A_avg_pf

* --- measure B (do not remove VinA; just change its AC to 0 so it doesn't interfere) ---
alter VinA ac=0 dc=0
* ensure A is held low
alter Va_const dc=0
* turn on VinB as AC sensor
VinB B 0 DC 0.1 AC 1

run
let input_cap_B_rise = -imag(i(VinB))/(2*PI*frequency)
meas ac B_rise_cap FIND input_cap_B_rise AT=1e6
let B_rise_pf = B_rise_cap * 1e12

alter VinB dc=1.7
run
let input_cap_B_fall = -imag(i(VinB))/(2*PI*frequency)
meas ac B_fall_cap FIND input_cap_B_fall AT=1e6
let B_fall_pf = B_fall_cap * 1e12

let B_avg_pf = (B_rise_pf + B_fall_pf)/2

echo "=== INPUT CAPACITANCE: PIN B ==="
echo "B rise (pF): " B_rise_pf
echo "B fall (pF): " B_fall_pf
echo "B avg  (pF): " B_avg_pf

echo ""
echo "=== FOR LIBERTY FILE ==="
echo "Input Pins | Rise Cap (pF) | Fall Cap (pF) | Average Cap (pF)"
echo "A          |" A_rise_pf " | " A_fall_pf " | " A_avg_pf
echo "B          |" B_rise_pf " | " B_fall_pf " | " B_avg_pf

.endc
.end
