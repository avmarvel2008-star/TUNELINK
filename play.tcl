# Adds the command:  play "CCGGAAG-(CEG)"
set tl_dir [file normalize [file dirname [info script]]]
if {[llength [get_files -quiet tb_play.v]] == 0} {
    add_files -fileset sim_1 $tl_dir/sim/tb_play.v
}
proc play {notes} {
    global tl_dir
    set f [open $tl_dir/notes.txt w]
    puts -nonewline $f $notes
    close $f
    catch {close_sim -quiet}
    set_property top tb_play [get_filesets sim_1]
    update_compile_order -fileset sim_1
    launch_simulation
    run all
    close_sim
    puts "Play this file: $tl_dir/mynotes.wav"
}
