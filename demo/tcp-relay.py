"""Relays 127.0.0.1:<port> to <host>:<port2> (one TCP connection per client connection).

macOS gates a Mac app's LAN connections behind the Local Network permission; loopback is exempt. The demo
points the app at this relay so the recording does not depend on that permission.
Usage: python3 tcp-relay.py <listen port> <target host> <target port>
"""
import asyncio
import sys

LISTEN, HOST, PORT = int(sys.argv[1]), sys.argv[2], int(sys.argv[3])


async def pipe(reader, writer):
    try:
        while data := await reader.read(65536):
            writer.write(data)
            await writer.drain()
    except (ConnectionError, asyncio.CancelledError):
        pass
    finally:
        writer.close()


async def handle(client_reader, client_writer):
    try:
        server_reader, server_writer = await asyncio.open_connection(HOST, PORT)
    except OSError:
        client_writer.close()
        return
    await asyncio.gather(pipe(client_reader, server_writer), pipe(server_reader, client_writer))


async def main():
    server = await asyncio.start_server(handle, "127.0.0.1", LISTEN)
    async with server:
        await server.serve_forever()


asyncio.run(main())
