# Fable iteration · teacher camera transition

[Watch the reference animation](https://x.com/sucodeee/status/2125331380058091832/video/1). Watch how the letters lose their edges into drifting particles and then resolve. Apply that motion to the teacher camera tile in the active lesson.

Start from `app/lib/lesson/teacher_camera_tile.dart`. When the teacher switches the camera off, let the upper-left corner appear to break apart first. Carry a soft diagonal edge across the tile toward the physical right, with a sparse trail of fine particles following its contour. The camera-off glyph should settle as the edge passes. When the camera comes back, form the live picture from the right edge back toward the left. Use the existing beige and night call palettes. Keep the movement slow enough to follow in the small tile, roughly 600–750 milliseconds.

Detach muted video immediately. Animate the departing shape with an abstract surface in the call palette. Keep audio and tile dimensions steady. Quick toggles should reverse smoothly, and Reduce Motion should switch instantly. Keep the change inside the camera presentation layer.

Show a recording of off → on → off on a compact pupil screen and a wide teacher screen. Check the listening parent sees the same transition and that the renderer is absent while muted. Use a synthetic camera for the recording.
