FROM node:20-alpine
WORKDIR /app
COPY package.json ./
RUN npm install --only=production
COPY server.js ./server.js
ENV PORT=3000
EXPOSE 3000
CMD ["npm","start"]
