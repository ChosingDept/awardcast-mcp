# A stdio bridge to the hosted AwardCast MCP server.
#
# WHY THIS EXISTS. AwardCast is not a packaged server: it runs hosted at
# https://awardcast.ai/mcp over Streamable HTTP, with no auth. Two things still want a
# container. Clients that only speak stdio need a local process to talk to, and directory
# listings validate a server by starting it and sending an introspection request. This image
# serves both without duplicating the server or shipping a second copy of its code.
#
# It is a bridge, not the server. Every request here goes to the same public endpoint you
# would call with curl.
FROM node:22-alpine

# Pinned on purpose. `latest` in an image whose job is to prove the server works means a
# third party's release can fail the build, and a directory would then mark the server broken.
RUN npm install -g mcp-remote@0.1.29

ENV MCP_URL=https://awardcast.ai/mcp
ENTRYPOINT ["sh","-c","exec npx -y mcp-remote \"$MCP_URL\""]
