* Timing Characterization for Buffer - Systematic Sweep
.lib /usr/local/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt

* Supply voltage
Vdd vdd 0 DC 1.8

* Parameters for sweep
.param input_slew=10p
.param output_load=0.5f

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

* Input pulse with parameterized slew
Vin in 0 pulse(0 1.8 0 'input_slew' 'input_slew' 2n 4n)

* Buffer instance
X1 in out vdd 0 BUFFER

* Output load capacitance
Cload out 0 'output_load'

* Simulation
.tran 1p 10n

.control
* Define arrays for results
set input_slews = ( 10p 100p 1000p )
set output_loads = ( 0.5f 10f 100f )

echo "=== TIMING CHARACTERIZATION RESULTS ==="
echo "Input_Slew(ps) | Output_Load(fF) | Rise_Trans(ns) | Fall_Trans(ns) | Rise_Delay(ns) | Fall_Delay(ns)"
echo "---------------|-----------------|---------------|---------------|---------------|---------------"

* Nested loop for all combinations
foreach in_slew $input_slews
    foreach out_cap $output_loads
        * Set parameters
        alterparam input_slew=$in_slew
        alterparam output_load=$out_cap
        
        * Reset and run simulation
        reset
        run
        
        * Measure transition times (20% to 80% of VDD)
        meas tran trise TRIG v(out) VAL=0.36 RISE=1 TARG v(out) VAL=1.44 RISE=1
        meas tran tfall TRIG v(out) VAL=1.44 FALL=1 TARG v(out) VAL=0.36 FALL=1
        
        * Measure propagation delays (50% to 50%)
        meas tran tpLH TRIG v(in) VAL=0.9 RISE=1 TARG v(out) VAL=0.9 RISE=1
        meas tran tpHL TRIG v(in) VAL=0.9 FALL=1 TARG v(out) VAL=0.9 FALL=1
        
        * Convert to ns for display
        let trise_ns = trise * 1e9
        let tfall_ns = tfall * 1e9  
        let tpLH_ns = tpLH * 1e9
        let tpHL_ns = tpHL * 1e9
        
        * Convert input slew and output load for display
        if $in_slew = 10p
            set in_slew_str = "10"
        end
        if $in_slew = 100p  
            set in_slew_str = "100"
        end
        if $in_slew = 1000p
            set in_slew_str = "1000"
        end
        
        if $out_cap = 0.5f
            set out_cap_str = "0.5"
        end
        if $out_cap = 10f
            set out_cap_str = "10"  
        end
        if $out_cap = 100f
            set out_cap_str = "100"
        end
        
        * Print results in table format
        print $in_slew_str $out_cap_str trise_ns tfall_ns tpLH_ns tpHL_ns
        echo "$in_slew_str          | $out_cap_str             | " trise_ns "      | " tfall_ns "      | " tpLH_ns "      | " tpHL_ns
    end
end

echo ""
echo "=== COPY THESE VALUES TO LIBERTY FILE ==="
echo "Transition Time Tables: Use Rise_Trans and Fall_Trans values"
echo "Propagation Delay Tables: Use Rise_Delay and Fall_Delay values"

.endc
.end
