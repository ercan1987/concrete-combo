# Nachbau des Supabase-Realtime-Protokolls (Phoenix JSON v1) für lokale Tests
import asyncio, json, websockets
topics = {}   # topic -> {ws: key}
metas = {}    # topic -> {key: meta}
async def send(ws, m):
    try: await ws.send(json.dumps(m))
    except Exception: pass
async def handler(ws):
    joined = {}
    try:
        async for raw in ws:
            m = json.loads(raw); t = m.get("topic"); ev = m.get("event"); ref = m.get("ref"); jr = m.get("join_ref")
            if ev == "heartbeat":
                await send(ws, {"topic":"phoenix","event":"phx_reply","payload":{"status":"ok","response":{}},"ref":ref}); continue
            if ev == "phx_join":
                key = m["payload"]["config"]["presence"]["key"]
                topics.setdefault(t, {})[ws] = key; joined[t] = key
                await send(ws, {"topic":t,"event":"phx_reply","payload":{"status":"ok","response":{"postgres_changes":[]}},"ref":ref,"join_ref":jr})
                st = {k: {"metas":[dict(v, phx_ref="x")]} for k, v in metas.get(t, {}).items()}
                await send(ws, {"topic":t,"event":"presence_state","payload":st,"ref":None})
                print("join", t, key, flush=True)
            elif ev == "presence":
                key = joined.get(t); meta = m["payload"]["payload"]
                metas.setdefault(t, {})[key] = meta
                for w in list(topics.get(t, {})):
                    await send(w, {"topic":t,"event":"presence_diff","payload":{"joins":{key:{"metas":[dict(meta, phx_ref="y")]}},"leaves":{}},"ref":None})
            elif ev == "broadcast":
                p = m["payload"]
                for w in list(topics.get(t, {})):
                    if w is not ws:
                        await send(w, {"topic":t,"event":"broadcast","payload":p,"ref":None})
                if p.get("event") == "c": print("chat", p["payload"], flush=True)
            elif ev == "phx_leave":
                pass
    finally:
        for t, key in joined.items():
            topics.get(t, {}).pop(ws, None); meta = metas.get(t, {}).pop(key, None)
            for w in list(topics.get(t, {})):
                await send(w, {"topic":t,"event":"presence_diff","payload":{"joins":{},"leaves":{key:{"metas":[meta or {}]}}},"ref":None})
            print("leave", t, key, flush=True)
async def main():
    async with websockets.serve(handler, "127.0.0.1", 8765):
        await asyncio.Future()
asyncio.run(main())
