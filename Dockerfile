# syntax=docker/dockerfile:1
# Optimiertes Dockerfile: Multi-Stage, kleines Runtime-Image, Layer-Caching, Non-Root

# ---------- Build-Stage ----------
FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:10.0-alpine AS build
WORKDIR /src

# Erst nur Projekt- und Lock-Datei -> Restore bleibt im Cache, solange sich Pakete nicht ändern
COPY global.json UrlShortener.csproj packages.lock.json ./
RUN --mount=type=cache,id=nuget,target=/root/.nuget/packages \
    dotnet restore UrlShortener.csproj --locked-mode

COPY . .
RUN --mount=type=cache,id=nuget,target=/root/.nuget/packages \
    dotnet publish UrlShortener.csproj -c Release --no-restore -o /app/publish /p:UseAppHost=false

# ---------- Runtime-Stage (nur ASP.NET-Runtime, kein SDK) ----------
FROM mcr.microsoft.com/dotnet/aspnet:10.0-alpine AS final
# Sicherheitsupdates für Basis-Image
RUN apk upgrade --no-cache
WORKDIR /app
COPY --from=build /app/publish .

ENV ASPNETCORE_HTTP_PORTS=8080 \
    ASPNETCORE_ENVIRONMENT=Production
EXPOSE 8080

# Nicht als root laufen
USER $APP_UID

HEALTHCHECK --interval=15s --timeout=3s --start-period=20s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1

ENTRYPOINT ["dotnet", "UrlShortener.dll"]
