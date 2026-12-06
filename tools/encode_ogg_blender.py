import bpy, sys
a = sys.argv[sys.argv.index("--")+1:]
src, dst, t0, t1, ch = a[0], a[1], float(a[2]), float(a[3]), a[4]
sc = bpy.context.scene
sc.render.fps = 1000; sc.render.fps_base = 1
se = sc.sequence_editor_create()
strips = se.strips if hasattr(se, "strips") else se.sequences
s = strips.new_sound("m", src, channel=1, frame_start=1)
s.frame_offset_start = int(t0*1000)
s.frame_final_end = 1 + int(round(t1*1000))
sc.frame_start = 1 + int(t0*1000) if False else s.frame_final_start
sc.frame_end = s.frame_final_end
sc.render.ffmpeg.audio_channels = ch
sc.render.ffmpeg.audio_mixrate = 32000
bpy.ops.sound.mixdown(filepath=dst, container='OGG', codec='VORBIS', format='S16', bitrate=int(a[5]), mixrate=32000, channels=ch)
print("OK", s.frame_final_start, s.frame_final_end)
