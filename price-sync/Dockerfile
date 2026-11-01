FROM mcr.microsoft.com/playwright:v1.64.1-noble
WORKDIR /service
COPY package*.json ./
RUN npm ci --omit=dev
COPY src ./src
COPY catalog.seed.json ./catalog.seed.json
ENV STORE=firestore NODE_ENV=production
USER pwuser
CMD ["node", "src/server.js"]
