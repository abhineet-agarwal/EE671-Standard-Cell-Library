* Correct Rise/Fall Power Characterization for Buffer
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

* Input pulse source
Vin in 0 pulse(0 1.8 0 10p 10p 2n 4n)

* Buffer instance
X1 in out vdd 0 BUFFER

* Output load
Cload out 0 0.5f

* Transient simulation
.tran 1p 8n

.control

echo "=== RISE AND FALL POWER CHARACTERIZATION ==="
echo "Input_Slew | Load | Rise_Power(nW) | Fall_Power(nW)"
echo "-----------|------|----------------|---------------"

* Define test conditions
set input_slews = ( 10p 100p 1000p )
set output_loads = ( 0.5f 10f 100f )

foreach in_slew $input_slews
    foreach out_cap $output_loads
        
        * Set input slew
        if $in_slew = 10p
            alter @Vin[pulse] = [ 0 1.8 0 10p 10p 2n 4n ]
            set slew_str = "10ps      "
        end
        if $in_slew = 100p
            alter @Vin[pulse] = [ 0 1.8 0 100p 100p 2n 4n ]
            set slew_str = "100ps     "
        end
        if $in_slew = 1000p
            alter @Vin[pulse] = [ 0 1.8 0 1000p 1000p 2n 4n ]
            set slew_str = "1000ps    "
        end
        
        * Set output load
        alter @Cload[capacitance] = $out_cap
        if $out_cap = 0.5f
            set load_str = "0.5f "
        end
        if $out_cap = 10f
            set load_str = "10f  "
        end
        if $out_cap = 100f
            set load_str = "100f "
        end
        
        * Run simulation
        run
        
        * Define power calculation
        let power_inst = -i(Vdd) * v(vdd)
        
        * Find transition times for first cycle
        meas tran t_rise_start WHEN v(out)=0.36 RISE=1
        meas tran t_rise_end WHEN v(out)=1.44 RISE=1
        meas tran t_fall_start WHEN v(out)=1.44 FALL=1  
        meas tran t_fall_end WHEN v(out)=0.36 FALL=1
        
        * Measure rise power (during rising transition only)
        if t_rise_start > 0 & t_rise_end > t_rise_start
            meas tran rise_power_val AVG power_inst FROM=t_rise_start TO=t_rise_end
            let rise_power_nw = rise_power_val * 1e9
        else
            let rise_power_nw = 0
        end
        
        * Measure fall power (during falling transition only)
        if t_fall_start > 0 & t_fall_end > t_fall_start
            meas tran fall_power_val AVG power_inst FROM=t_fall_start TO=t_fall_end
            let fall_power_nw = fall_power_val * 1e9
        else
            let fall_power_nw = 0
        end
        
        * Print results
        print rise_power_nw fall_power_nw
        echo "$slew_str | $load_str | " rise_power_nw "      | " fall_power_nw
        
        * Reset for next iteration
        reset
    end
end

echo ""
echo "=== STATIC POWER (from previous simulation) ==="
echo "A=0: 0.112 nW"
echo "A=1: 0.112 nW"

echo ""
echo "=== FOR LIBERTY FILE ==="
echo "Use Rise_Power values for Rise Power table"
echo "Use Fall_Power values for Fall Power table"
echo "They should be different - rise typically higher than fall"

.endc
.end