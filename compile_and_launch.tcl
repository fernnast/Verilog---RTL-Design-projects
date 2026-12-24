
if {[file exists work]} {
    vdel -all
}
vlib work
vmap work work

vlog -work work Cinematica_Inversa.v
vlog -work work Ley_De_Control.v

vsimulink Ley_De_Control -t 1ns -voptargs=+acc -f parameter_Ley_De_Control.cfg

add wave -divider "Reloj y Control"
add wave /Ley_De_Control/clk
add wave /Ley_De_Control/rst_n
add wave /Ley_De_Control/valid_ik

add wave -divider "Entradas Deseadas (32-bit Float)"
add wave -radix hexadecimal /Ley_De_Control/qd_1
add wave -radix hexadecimal /Ley_De_Control/qd_2
add wave -radix hexadecimal /Ley_De_Control/qd_3

add wave -divider "Estados Reales del Robot (32-bit Float)"
add wave -radix hexadecimal /Ley_De_Control/q_1
add wave -radix hexadecimal /Ley_De_Control/q_2
add wave -radix hexadecimal /Ley_De_Control/q_3
add wave -radix hexadecimal /Ley_De_Control/qp_1
add wave -radix hexadecimal /Ley_De_Control/qp_2
add wave -radix hexadecimal /Ley_De_Control/qp_3

add wave -divider "Salidas de Torque (32-bit Float)"
add wave -radix hexadecimal /Ley_De_Control/u1_out
add wave -radix hexadecimal /Ley_De_Control/u2_out
add wave -radix hexadecimal /Ley_De_Control/u3_out

