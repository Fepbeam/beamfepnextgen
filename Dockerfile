FROM node:22.16.0-bookworm-slim
WORKDIR /app
COPY package.json ./
COPY index.js questions.json ./
COPY index.html styles.css app.js config.js ./
ENV NODE_ENV=production PORT=3000 DATA_DIR=/data
RUN mkdir -p /data && chown -R node:node /app /data
USER node
VOLUME ["/data"]
EXPOSE 3000
CMD ["npm", "start"]
