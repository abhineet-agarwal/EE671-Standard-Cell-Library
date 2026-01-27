* and2b_power_fixed.sp
* Dynamic (rise/fall) and static power characterization for AND2B PEX
.lib /usr/local/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt

.options gmin=1e-12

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

* Provide DC path for floating internal nets
Rsh_a661 a_661_14# 0 1e9
Rsh_a365 a_365_18# 0 1e9
Rsh_a706 a_706_14# 0 1e9

* Output pad so we can attach load cleanly
Rtie out outnode 1u
.param output_load = 0.5f
Cload outnode 0 {output_load}

* Parameters: input slew and per-pin amplitude (pa/pb)
.param input_slew = 10p
.param pa = 1.8
.param pb = 1.8

* Stimulus sources with small series Rs for damping (prevents timestep-too-small)
* Use delay=1n so edges occur inside the transient window
Vina_src VA_DRV 0 pulse(0 {pa} 1n {input_slew} {input_slew} 6n 12n)
Rsa VA_DRV A 50
Vinb_src VB_DRV 0 pulse(0 {pb} 1n {input_slew} {input_slew} 6n 12n)
Rsb VB_DRV B 50

* Transient simulation window
.tran 1p 12n

.control
echo "=== RISE AND FALL POWER CHARACTERIZATION FOR AND2B (fixed) ==="
echo "Related | Input_Slew(ps) | Output_Load(fF) | Rise_Power(nW) | Fall_Power(nW)"
echo "--------|----------------|------------------|----------------|---------------"

set input_slews = ( 10p 100p 1000p )
set output_loads = ( 0.5f 10f 100f )

* ------- RELATED=A (toggle A, hold B low) -------
foreach in_slew $input_slews
  foreach out_cap $output_loads
    alterparam input_slew = $in_slew
    alterparam output_load = $out_cap

    * hold B low, toggle A
    alterparam pa = 1.8
    alterparam pb = 0.0
    alter @Cload[capacitance] = $out_cap

    reset
    run

    let power_inst = -i(Vdd) * v(vdd)

    meas tran t_rise_start WHEN v(outnode)=0.36 RISE=1
    meas tran t_rise_end   WHEN v(outnode)=1.44 RISE=1
    meas tran t_fall_start WHEN v(outnode)=1.44 FALL=1
    meas tran t_fall_end   WHEN v(outnode)=0.36 FALL=1

    * compute rise average power if measurements exist
    if ( t_rise_start > 0 & t_rise_end > t_rise_start )
      meas tran rise_power_val AVG power_inst FROM=t_rise_start TO=t_rise_end
      let rise_power_nw = rise_power_val * 1e9
    else
      let rise_power_nw = -1
    end

    * compute fall average power if measurements exist
    if ( t_fall_start > 0 & t_fall_end > t_fall_start )
      meas tran fall_power_val AVG power_inst FROM=t_fall_start TO=t_fall_end
      let fall_power_nw = fall_power_val * 1e9
    else
      let fall_power_nw = -1
    end

    * pretty strings
    if $in_slew = 10p
      set in_slew_str = "10"
    else
      if $in_slew = 100p
        set in_slew_str = "100"
      else
        set in_slew_str = "1000"
      end
    end

    if $out_cap = 0.5f
      set out_cap_str = "0.5"
    else
      if $out_cap = 10f
        set out_cap_str = "10"
      else
        set out_cap_str = "100"
      end
    end

    echo "A       | " in_slew_str "            | " out_cap_str "              | " rise_power_nw "       | " fall_power_nw
  end
end

* ------- RELATED=B (toggle B, hold A low) -------
foreach in_slew $input_slews
  foreach out_cap $output_loads
    alterparam input_slew = $in_slew
    alterparam output_load = $out_cap

    * hold A low, toggle B
    alterparam pa = 0.0
    alterparam pb = 1.8
    alter @Cload[capacitance] = $out_cap

    reset
    run

    let power_inst = -i(Vdd) * v(vdd)

    meas tran t_rise_start WHEN v(outnode)=0.36 RISE=1
    meas tran t_rise_end   WHEN v(outnode)=1.44 RISE=1
    meas tran t_fall_start WHEN v(outnode)=1.44 FALL=1
    meas tran t_fall_end   WHEN v(outnode)=0.36 FALL=1

    if ( t_rise_start > 0 & t_rise_end > t_rise_start )
      meas tran rise_power_val AVG power_inst FROM=t_rise_start TO=t_rise_end
      let rise_power_nw = rise_power_val * 1e9
    else
      let rise_power_nw = -1
    end

    if ( t_fall_start > 0 & t_fall_end > t_fall_start )
      meas tran fall_power_val AVG power_inst FROM=t_fall_start TO=t_fall_end
      let fall_power_nw = fall_power_val * 1e9
    else
      let fall_power_nw = -1
    end

    if $in_slew = 10p
      set in_slew_str = "10"
    else
      if $in_slew = 100p
        set in_slew_str = "100"
      else
        set in_slew_str = "1000"
      end
    end

    if $out_cap = 0.5f
      set out_cap_str = "0.5"
    else
      if $out_cap = 10f
        set out_cap_str = "10"
      else
        set out_cap_str = "100"
      end
    end

    echo "B       | " in_slew_str "            | " out_cap_str "              | " rise_power_nw "       | " fall_power_nw
  end
end

echo ""
echo "=== STATIC POWER (Leakage) for input combinations (nW) ==="
echo "AB  | Power(nW)"

* Static power by setting pa/pb DC (no pulses)
foreach aval ( 0 1 )
  foreach bval ( 0 1 )
    if $aval = 0
      alterparam pa = 0.0
    else
      alterparam pa = 1.8
    end

    if $bval = 0
      alterparam pb = 0.0
    else
      alterparam pb = 1.8
    end

    * Make sources DC by using very long pulse (edge outside measurement window) - here we'll simply run a DC operating point and measure i(Vdd)
    reset
    op
    * measure DC current delivered by Vdd
    meas dc Idd FIND I(Vdd)
    * If measurement exists, compute power
    if ("Idd" != "")
      let PnW = (-Idd * 1.8) * 1e9
    else
      let PnW = -1
    end

    echo $aval$bval " | " PnW
  end
end

echo ""
echo "=== FOR LIBERTY FILE ==="
echo "Use Rise_Power and Fall_Power values above (nW). -1 indicates measurement failed (out of interval)."

.endc
.end
