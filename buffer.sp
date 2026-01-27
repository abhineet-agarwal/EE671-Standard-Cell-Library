* Buffer Optimization - Finding optimal PMOS width
.lib /usr/local/share/pdk/sky130A/libs.tech/ngspice/sky130.lib.spice tt

* Supply voltage
Vdd vdd gnd DC 1.8

* Input pulse (rail-to-rail square wave, 20ps rise/fall time)
Vin in gnd pulse(0 1.8 0p 20p 20p 1n 2n)

* Buffer Circuit - Two inverters in series
* Using a parameter for PMOS width optimization
.param wp=1.46
.param wn=0.49

* Calculate area and perimeter for PMOS
.param as_p='wp*0.3'
.param ps_p='2*(wp+0.3)'
.param as_n='wn*0.3'
.param ps_n='2*(wn+0.3)'

* First Inverter
xm1p net1 in vdd vdd sky130_fd_pr__pfet_01v8 l=0.15 w='wp' as='as_p' ad='as_p' ps='ps_p' pd='ps_p'
xm1n net1 in gnd gnd sky130_fd_pr__nfet_01v8 l=0.15 w='wn' as='as_n' ad='as_n' ps='ps_n' pd='ps_n'

* Second Inverter  
xm2p out net1 vdd vdd sky130_fd_pr__pfet_01v8 l=0.15 w='wp' as='as_p' ad='as_p' ps='ps_p' pd='ps_p'
xm2n out net1 gnd gnd sky130_fd_pr__nfet_01v8 l=0.15 w='wn' as='as_n' ad='as_n' ps='ps_n' pd='ps_n'

* Load Inverter 
xm3p out2 out vdd vdd sky130_fd_pr__pfet_01v8 l=0.15 w=1.24 as=0.371 ad=0.371 ps=3.07 pd=3.07
xm3n out2 out gnd gnd sky130_fd_pr__nfet_01v8 l=0.15 w=0.42 as=0.126 ad=0.126 ps=1.44 pd=1.44

* Simulation command
.tran 1ps 4ns 0 1p

.control
run

* Save data to CSV
wrdata buffer_data.csv in out2

* Automatic rise/fall time measurements
meas tran trise trig out val=0.18 rise=2 targ out val=1.44 rise=2
meas tran tfall trig out val=1.62 fall=2 targ out val=0.36 fall=2

* Propagation delay measurements
meas tran tphl trig in val=0.9 fall=1 targ out val=0.9 rise=1
meas tran tplh trig in val=0.9 rise=2 targ out val=0.9 fall=2
let tpd = (tphl + tplh)/2

* Print results
print trise tfall tpd
echo "Rise Time (20%-80%): " trise
echo "Fall Time (80%-20%): " tfall
echo "Propagation Delay: " tpd

* Show plot
plot in out

.endc

.end
