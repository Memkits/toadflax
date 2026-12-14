import assert from "node:assert/strict";
import { test } from "node:test";
import * as c from "../js-out/calcit.core.mjs";
import { $Ref, $ednParseValue, $jsonParseValue } from "../js-out/$runtime.mjs";
import * as app from "../js-out/app.comp.container.mjs";
import { store, Op, Chapter, ChatSession, chat_state, message_box_state, decode_store_edn } from "../js-out/app.schema.mjs";
import { event__GT_edn } from "../js-out/respo.util.format.mjs";
import { updater } from "../js-out/app.updater.mjs";
import { new_reel } from "../js-out/reel.typed.mjs";
import { make_string } from "../js-out/respo.render.html.mjs";
import { comp_md_block } from "../js-out/respo-md.comp.md.mjs";
import { component_$q_, component_tree } from "../js-out/respo.util.detect.mjs";
const t = c.init_tags(["store", "router", "states", "chapters", "current-chapter-id", "title", "summary", "content", "id", "settings", "update-chapter", "delete-chapter", "data", "answer", "some", "none", "gemini"]);
const map = (...pairs) => c._$n__$M_(...pairs.flat());
const read = (value, key) => c.option_$o_unwrap(c.get(value, t[key] ?? c.init_tags([key])[key]));
const op = (key, ...args) => c._PCT__$o__$o_(Op, t[key] ?? c.init_tags([key])[key], ...args);
const some = (value) => Object.freeze({ __enum: "calcit.core/Option", tag: "some", fields: [value] });
const none = () => Object.freeze({ __enum: "calcit.core/Option", tag: "none", fields: [] });
const chapter = (id) => Object.freeze({ __struct: "app.schema/Chapter", "order-key": id, id: some(id), title: `Title ${id}`, summary: "Summary", content: "Body" });
const parseJson = (obj) => {
  const res = $jsonParseValue(typeof obj === "string" ? obj : JSON.stringify(obj));
  assert.equal(res.tag, "ok");
  return res.fields[0];
};

test("chapter and session delete clicks stop propagation and dispatch once", () => {
  const key = (name) => c.init_tags([name])[name];
  function clickHandlers(component) {
    const handlers = [];
    function visit(node) {
      if (node && typeof node === "object" && "__enum" in node) {
        if (node.tag === "none") return;
        visit(node.fields[0]);
        return;
      }
      if (component_$q_(node)) {
        visit(c.option_$o_unwrap(component_tree(node)));
        return;
      }
      const event = c.get(node, key("event"));
      if (c.option_$o_some_$q_(event)) {
        const click = c.get(c.option_$o_unwrap(event), key("click"));
        if (c.option_$o_some_$q_(click)) handlers.push(c.option_$o_unwrap(click));
      }
      const children = c.get(node, key("children"));
      if (c.option_$o_some_$q_(children)) {
        for (const child of Array.from(c.option_$o_unwrap(children))) {
          const nested = c.option_$o_unwrap(c.get(child, key("node")));
          if (nested) visit(nested);
        }
      }
    }
    visit(component);
    return handlers;
  }
  const session = Object.freeze({ __struct: "app.schema/ChatSession", id: "s1", "created-at": 0, messages: [], model: t.gemini, preview: "demo", "is-history?": true });
  for (const [component, expected] of [
    [app.comp_chapter_item(chapter("T"), false, () => {}, (id, dispatch) => dispatch(id)), "T"],
    [app.comp_sessions_modal([session], () => {}, () => {}), "s1"],
  ]) {
    const handlers = clickHandlers(component);
    assert.equal(handlers.length, 2);
    const event = new Event("click", { bubbles: true });
    const calls = [];
    handlers[1](event__GT_edn(event), (value) => calls.push(value));
    assert.equal(event.cancelBubble, true);
    assert.equal(calls.length, 1);
    assert.equal(typeof calls[0] === "string" ? calls[0] : calls[0].fields[0], expected);
  }
});

test("missing and null chapter selection returns none rather than raw nil", () => {
  const chapters = map("T", chapter("T"));
  const restored = decode_store_edn($ednParseValue("{} (:current-chapter-id nil)").fields[0]);
  assert.equal(c.option_$o_unwrap_or(app.get_current_chapter(chapters, read(restored, "current-chapter-id")), null), null);
  assert.equal(c.option_$o_unwrap_or(app.get_current_chapter(chapters, some("missing")), null), null);
  assert.equal(c.option_$o_unwrap(read(c.option_$o_unwrap(app.get_current_chapter(chapters, some("T"))), "id")), "T");
});
test("actual initial container renders with a typed Reel and no chapter selected", () => {
  const root = new_reel(store);
  const html = make_string(app.comp_container(root, () => {}));
  assert.ok(html.length > 100);
  assert.ok(!html.includes("Loading..."));
  const loadingState = { ...chat_state, "loading?": true };
  const loading = { ...store, states: map(t.data, loadingState) };
  assert.ok(make_string(app.comp_container(new_reel(loading), () => {})).includes("Loading..."));
});
test("selected chapter and real Markdown block output remain renderable", () => {
  const before = { ...store, chapters: map("T", chapter("T")), "current-chapter-id": some("T") };
  const html = make_string(app.comp_container(new_reel(before), () => {}));
  assert.ok(html.includes("Title T"));
  assert.ok(html.includes("Body"));
  const messages = app.append_user_message([], "**Fixture** message");
  assert.equal(messages.length, 1);
  assert.ok(make_string(comp_md_block("**Fixture** message", map())).includes("Fixture"));
});
test("chapter sorting unwraps pair Options and preserves lexical order", () => {
  const chapters = map("z", chapter("z"), "A", chapter("A"), "T", chapter("T"));
  const sorted = app.get_sorted_chapters(chapters);
  assert.deepEqual([0, 1, 2].map((i) => c.option_$o_unwrap(read(sorted[i], "id"))), ["A", "T", "z"]);
});
test("single Enum updates and deletion preserve other chapters and immutable old store", () => {
  const chapters = map("A", chapter("A"), "T", chapter("T"));
  const before = { ...store, chapters };
  const changed = updater(before, op("update-chapter", "A", map(t.content, "Changed")), "op", 0);
  assert.equal(read(read(changed, "chapters").get("A"), "content"), "Changed");
  assert.equal(read(chapters.get("A"), "content"), "Body");
  const deleted = updater(changed, op("delete-chapter", "A"), "op2", 0);
  assert.equal(read(deleted, "chapters").has("A"), false);
  assert.equal(read(read(deleted, "chapters").get("T"), "content"), "Body");
});
test("whole-store state operation retains chapters and router", () => {
  const before = { ...store, router: t.settings };
  const editorChat = { ...chat_state, answer: some("saved") };
  const next = updater(before, op("states", ["editor"], editorChat), "op", 0);
  assert.equal(read(next, "router"), t.settings);
  assert.equal(read(next, "chapters"), read(before, "chapters"));
  assert.equal(c.option_$o_unwrap(read(read(read(next, "states").get("editor"), "data"), "answer")), "saved");
});

test("fill-text checks input and preserves explicit submit false", () => {
  const tags = c.init_tags(["handler"]);
  const submits = [];
  const updates = [];
  const listener = app.on_fill([], message_box_state, (...args) => { submits.push(args); });
  const handler = c.option_$o_unwrap(c.get(listener, tags.handler));
  const boxFill = (text, submit) => Object.freeze({ __kind: "any", typeKey: "struct:app.comp.container/FillEvent[]", typeHash: "8936955680634497687", value: Object.freeze({ __struct: "app.comp.container/FillEvent", text, "submit?": submit }) });
  handler(boxFill("合成文本 🐈", false), (value) => { updates.push(value); });
  assert.equal(updates.length, 1);
  assert.equal(submits.length, 0);
  handler(boxFill("default submit", true), (value) => { updates.push(value); });
  assert.equal(submits.length, 1);
  assert.deepEqual(submits[0].slice(0, 3), ["default submit", false, false]);
  assert.equal(updates.length, 2);
});

test("SDK interaction outputs become checked text and tool records", () => {
  const result = app.extract_interaction_outputs({
    id: "offline-interaction",
    outputs: [
      { type: "text", text: "合成回复 🐈" },
      { type: "function_call", id: "call-1", name: "get-chapter", arguments: { chapterId: "T" } },
      { type: "thought", text: "not answer text" },
    ],
  });
  assert.equal(read(result, "text"), "合成回复 🐈");
  assert.equal(read(result, "interaction-id"), "offline-interaction");
  const calls = read(result, "function-calls");
  assert.equal(calls.length, 1);
  const call = calls[0];
  assert.equal(read(call, "name"), "get-chapter");
  const callArgs = read(call, "arguments");
  assert.equal(callArgs.tag, "object");
  assert.equal(callArgs.fields[0].get("chapterId").fields[0], "T");
  assert.equal(read(app.extract_interaction_outputs({ id: "empty" }), "text"), "");
  assert.throws(() => app.extract_interaction_outputs({ id: 42 }), /string/i);
  assert.throws(() => app.extract_interaction_outputs({ id: "bad", outputs: [{ type: "function_call", id: "x", name: "x", arguments: 42 }] }), /map/i);
});

test("chapter tools accept SDK objects and JSON strings without mutating old chapters", () => {
  const chapters = map("A", chapter("A"), "T", chapter("T"));
  const config = read(store, "novel-config");
  const updates = [];
  const dispatch = (value) => { updates.push(value); };
  const get = app.handle_chapter_tool_call("get-chapter", parseJson({ chapter_id: "T" }), chapters, dispatch, config);
  assert.equal(read(get, "ok?"), true);
  assert.equal(read(read(get, "chapter"), "title"), "Title T");
  app.handle_chapter_tool_call("update-chapter-meta", parseJson(JSON.stringify({ chapterId: "T", summary: "新概要" })), chapters, dispatch, config);
  assert.equal(updates.length, 1);
  const changed = updater({ ...store, chapters }, updates[0], "tool", 0);
  assert.equal(read(read(changed, "chapters").get("T"), "summary"), "新概要");
  assert.equal(read(read(changed, "chapters").get("T"), "title"), "Title T");
  assert.equal(read(chapters.get("T"), "summary"), "Summary");
  assert.throws(() => app.handle_chapter_tool_call("update-chapter-content", parseJson({ chapterId: "T", content: 42 }), chapters, dispatch, config), /string/i);
  assert.equal(updates.length, 1);
});

test("actual async SDK entry accepts an offline client and finishes after loading", async () => {
  const oldClient = c.deref(app._$s_gen_ai_new);
  const requests = [];
  const updates = [];
  const interactions = {
    async create(request) {
      assert.equal(this, interactions);
      requests.push(request);
      return { id: "offline-final", outputs: [{ type: "text", text: "离线完成 🐈" }] };
    },
    async get() { throw new Error("Unexpected interaction lookup for a text-only response"); },
  };
  c.reset_$x_(app._$s_gen_ai_new, { interactions });
  try {
    await app.call_genai_msg_v2_$x_(
      t.gemini, [], read(store, "chapters"), read(store, "novel-config"),
      chat_state, "offline prompt", false, false, null,
      (value) => { updates.push(value); }, new $Ref(""), new $Ref(""), none(),
    );
    assert.equal(requests.length, 1);
    assert.equal(typeof requests[0].model, "string");
    assert.ok(JSON.stringify(requests[0]).includes("offline prompt"));
    let next = store;
    const loading = [];
    for (const update of updates) {
      next = updater(next, update, "offline-sdk", 0);
      loading.push(read(read(read(next, "states"), "data"), "loading?"));
    }
    assert.deepEqual(loading, [true, false]);
    const state = read(read(next, "states"), "data");
    assert.equal(read(state, "done?"), true);
    assert.equal(c.option_$o_unwrap(read(state, "answer")), "离线完成 🐈");
    assert.equal(c.option_$o_unwrap(read(state, "interaction-id")), "offline-final");
  } finally {
    c.reset_$x_(app._$s_gen_ai_new, oldClient);
  }
});

test("offline agent tool round preserves the chapter mutation and final answer", async () => {
  const oldClient = c.deref(app._$s_gen_ai_new);
  const pending = { id: "offline-tool", outputs: [{ type: "function_call", id: "call-create", name: "create-chapter", arguments: { title: "离线章节", summary: "合成概要" } }] };
  const final = { id: "offline-tool-final", outputs: [{ type: "text", text: "章节已创建" }] };
  const requests = [];
  const lookups = [];
  let next = store;
  c.reset_$x_(app._$s_gen_ai_new, {
    interactions: {
      async create(request) { requests.push(request); return requests.length === 1 ? pending : final; },
      async get(id) { lookups.push(id); return id === pending.id ? pending : final; },
    },
  });
  try {
    await app.call_genai_msg_v2_$x_(
      t.gemini, [], read(store, "chapters"), read(store, "novel-config"),
      chat_state, "offline tool prompt", false, false, null,
      (value) => { next = updater(next, value, "offline-tool", 0); }, new $Ref(""), new $Ref(""), none(),
    );
    assert.equal(requests.length, 2);
    assert.equal(requests[1].previous_interaction_id, pending.id);
    assert.equal(requests[1].input[0].call_id, "call-create");
    assert.deepEqual(lookups, [pending.id, final.id]);
    assert.equal(read(next, "chapters").size, 1);
    const state = read(read(next, "states"), "data");
    assert.equal(read(state, "loading?"), false);
    assert.equal(read(state, "done?"), true);
    assert.equal(c.option_$o_unwrap(read(state, "answer")), "章节已创建");
  } finally {
    c.reset_$x_(app._$s_gen_ai_new, oldClient);
  }
});
