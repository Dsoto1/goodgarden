// A crest travels across the meadow. Evaluate at vertices only. Close
// neighbours share the broad movement even in separate MultiMesh batches.
float breeze_crest(vec2 xz, float seconds) {
	float wave = .5 + .5 * sin(dot(xz, vec2(.64, .31)) + seconds * 1.52);
	return wave * wave;
}
