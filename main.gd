extends Node3D
## GoobTest: boots OpenXR, loads the supplied GoobLabs environment and drives the player avatar.

var player: XROrigin3D
var me: Node3D
var vr_menu: Node3D
var _xr_interface: XRInterface

func _ready() -> void:
    _initialize_openxr()
    preload("res://map.gd").build(self)

    player = preload("res://player.gd").new()
    add_child(player)

    me = preload("res://goob.gd").new()
    add_child(me)
    me.setup(true)

    vr_menu = preload("res://menu.gd").new()
    vr_menu.setup(player.camera, player.grip[0], player.aim[0])

    player.moved.connect(_update_goob)

func _initialize_openxr() -> void:
    _xr_interface = XRServer.find_interface("OpenXR")
    if _xr_interface == null:
        push_warning("OpenXR interface was not found. Running in desktop preview mode.")
        return

    if not _xr_interface.is_initialized():
        if not _xr_interface.initialize():
            push_error("OpenXR initialization failed. Check the Quest runtime and Android XR export settings.")
            return

    get_viewport().use_xr = true
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    var callback := _on_session_begun.bind(_xr_interface)
    if not _xr_interface.session_begun.is_connected(callback):
        _xr_interface.session_begun.connect(callback)

func _on_session_begun(xr: XRInterface) -> void:
    var hz: float = xr.get_display_refresh_rate()
    if hz > 0.0:
        Engine.physics_ticks_per_second = int(round(hz))

func _update_goob(delta: float) -> void:
    if not is_instance_valid(player) or not is_instance_valid(me):
        return

    var pull_basis := Basis.IDENTITY
    if player.arm_pull_side >= 0:
        pull_basis = player.aim_basis(1 - player.arm_pull_side)
    me.set_arm_pull(player.arm_pull_side, player.arm_pull_target, pull_basis, player.arm_pull_torn)

    var head: Transform3D = player.camera.global_transform
    var left_hand := Transform3D(player.aim_basis(0), player.hand_pos[0])
    var right_hand := Transform3D(player.aim_basis(1), player.hand_pos[1])
    me.pose(head, left_hand, right_hand, delta)
