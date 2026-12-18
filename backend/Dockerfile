# ---------- Build stage ----------
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q clean package -DskipTests

# ---------- Runtime stage ----------
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
RUN addgroup -S app && adduser -S app -G app
COPY --from=build /app/target/food-api-1.0.0.jar app.jar
USER app
EXPOSE 8080
# MySQL connection comes from env vars: SPRING_DATASOURCE_URL / _USERNAME / _PASSWORD
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
