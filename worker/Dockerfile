
# Stage 1 - Build
FROM maven:3.9-eclipse-temurin-25 AS builder

WORKDIR /app

COPY pom.xml .

RUN mvn dependency:go-offline

COPY src/ ./src/

RUN mvn package

# Stage 2 - Runtime
FROM eclipse-temurin:25-jre

WORKDIR /app

RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 \
    --gid appgroup --no-create-home appuser

COPY --from=builder /app/target/worker-jar-with-dependencies.jar worker.jar

USER appuser

EXPOSE 80

CMD ["java", "-jar", "worker.jar"]
