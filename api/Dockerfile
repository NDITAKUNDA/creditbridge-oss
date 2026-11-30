# syntax=docker/dockerfile:1

# ---- build ----
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY CreditBridge.Api/CreditBridge.Api.csproj CreditBridge.Api/
RUN dotnet restore CreditBridge.Api/CreditBridge.Api.csproj
COPY CreditBridge.Api/ CreditBridge.Api/
RUN dotnet publish CreditBridge.Api/CreditBridge.Api.csproj -c Release -o /app --no-restore

# ---- runtime ----
FROM mcr.microsoft.com/dotnet/aspnet:10.0
# libgomp1: OpenMP, used by ML.NET's FastTree native library
# libfontconfig1: font discovery for QuestPDF (PDF credit reports)
RUN apt-get update \
 && apt-get install -y --no-install-recommends libgomp1 libfontconfig1 curl \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app .
RUN mkdir -p /app/uploads && chown -R app:app /app/uploads
USER app
ENV ASPNETCORE_ENVIRONMENT=Production \
    PORT=5017
EXPOSE 5017
HEALTHCHECK --interval=10s --timeout=3s --start-period=30s --retries=10 \
  CMD curl -fsS http://localhost:5017/health || exit 1
ENTRYPOINT ["dotnet", "CreditBridge.Api.dll"]
