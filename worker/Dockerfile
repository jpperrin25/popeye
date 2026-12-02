# ==========================================
# STAGE 1 — BUILD
# ==========================================

FROM maven:3.9-eclipse-temurin-25 AS builder

WORKDIR /app

COPY pom.xml .

RUN mvn dependency:go-offline

COPY src/ ./src/

RUN mvn package


# ==========================================
# STAGE 2 — RUNTIME
# ==========================================

FROM eclipse-temurin:25-jre

WORKDIR /app

# Install HTTP healthcheck dependency
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-root application user
RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 \
    --gid appgroup --no-create-home appuser

# Copy compiled application
COPY --from=builder /app/target/worker-jar-with-dependencies.jar worker.jar

USER appuser

EXPOSE 80

CMD ["java", "-jar", "worker.jar"]
