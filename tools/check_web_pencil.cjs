// node tools/check_web_pencil.cjs build/web/index.js
// Run the exported Godot listeners with synthetic Safari touch lists. The
// canvas and native input boundary are doubles, not an iPad or a timing test.
const { readFileSync } = require('node:fs');
const { runInNewContext } = require('node:vm');
const assert = require('node:assert/strict');
const page = readFileSync(process.argv[2], 'utf8');
const start = page.indexOf('function touch_cb(type,evt)');
const end = page.indexOf('}function ', start);
assert.ok(start >= 0 && end > start && page.slice(start, end).includes('ggDragBoard'), 'patched Web template');

const handlers = {};
const heap = [];
const raw = [];
const mouse = [];
let first = null;
const context = {
	ggDragBoard: true,
	canvas: { getBoundingClientRect() {} },
	GodotConfig: { canvas: { focus() {} } },
	GodotEventListeners: { add(_, name, fn) { handlers[name] = fn; } },
	GodotInput: { computePosition(t) { return [t.clientX, t.clientY]; } },
	GodotRuntime: { setHeapValue(offset, v) { heap[offset] = v; } },
	ids: 0, coords: 128,
	// Godot 4.3 core/input/input.cpp only emulates a mouse for the first ID.
	func(type, count) {
		for (let i = 0; i < count; i++) {
			const id = heap[i * 4];
			const message = [type, id, heap[128 + i * 16]];
			raw.push(message);
			if (type === 0 && first === null) first = id;
			if (first === id) {
				mouse.push(message);
				if (type === 1) first = null;
			}
		}
	},
};
runInNewContext(page.slice(start, end), context);

function send(kind, changed, active) {
	let prevented = false;
	handlers['touch' + kind]({
		changedTouches: changed, touches: active, cancelable: kind !== 'cancel',
		preventDefault() { prevented = true; },
	});
	if (kind !== 'cancel') assert.ok(prevented, kind);
}
const hand = {identifier: 0, clientX: 111, clientY: 42, touchType: 'direct'};
const tip = {identifier: 8, clientX: 400, clientY: 88, touchType: 'stylus'};
const finger = {identifier: 3, clientX: 222, clientY: 10};

// Palm down, pen down, palm up mid-drag, pen lifted at final position.
send('start', [hand], [hand]);
send('start', [tip], [hand, tip]);
send('end', [hand], [tip]);
send('move', [{...tip, clientX: 600}], [tip]);
send('end', [{...tip, clientX: 716}], []);
assert.deepEqual(mouse.splice(0), [
	[0, 0, 111], [2, 0, -10000], [1, 0, -10000], [0, 8, 400], [2, 8, 600], [1, 8, 716],
], 'cancel palm before starting Pencil');

// Both contacts in one native list. Interrupt the pen without tapping.
send('start', [hand, tip], [hand, tip]);
send('cancel', [hand, tip], []);
assert.deepEqual(mouse.splice(0), [[0, 8, 400], [2, 8, -10000], [1, 8, -10000]], 'Pencil first');

// A stale ID, then reuse of the same ID after another missing end.
send('start', [hand], [hand]);
send('start', [finger], [finger]);
send('start', [finger], [finger]);
send('end', [finger], []);
assert.deepEqual(mouse.splice(0), [
	[0, 0, 111], [2, 0, -10000], [1, 0, -10000], [0, 3, 222],
	[2, 3, -10000], [1, 3, -10000], [0, 3, 222], [1, 3, 222],
], 'missing end does not block next drag');

// A second ordinary finger on a live board never steals control.
send('start', [finger], [finger]);
send('start', [hand], [finger, hand]);
send('end', [hand, finger], []);
assert.deepEqual(mouse.splice(0), [[0, 3, 222], [1, 3, 222]], 'ordinary drag');

// The piano receives all real contacts, in order, with no invented lifts.
context.ggDragBoard = false;
raw.length = 0;
send('start', [hand], [hand]);
send('start', [finger, tip], [hand, finger, tip]);
send('move', [tip, hand], [hand, finger, tip]);
send('end', [tip, finger, hand], []);
assert.deepEqual(raw, [
	[0, 0, 111], [0, 3, 222], [0, 8, 400], [2, 8, 400], [2, 0, 111],
	[1, 8, 400], [1, 3, 222], [1, 0, 111],
], 'multi-touch outside the activity');
console.log('5 exported touch cases passed');
