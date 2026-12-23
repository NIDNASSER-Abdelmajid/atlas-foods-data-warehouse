/*

	Projet: Atlas Food Data Warehouse
	Author: Abdelmajid NIDNASSER
	Description: Initialize database and schemas

*/

USE master;
GO

IF DB_ID('AtlasFoods_DW') IS NULL 
BEGIN
	CREATE DATABASE [AtlasFoods_DW];
END;
GO

USE [AtlasFoods_DW];
GO

IF SCHEMA_ID('src') IS NULL 
BEGIN
	EXEC('CREATE SCHEMA [src] AUTHORIZATION dbo;');
END;
GO

IF SCHEMA_ID('stg') IS NULL 
BEGIN
	EXEC('CREATE SCHEMA [stg] AUTHORIZATION dbo;');
END;
GO

IF SCHEMA_ID('dw') IS NULL 
BEGIN
	EXEC('CREATE SCHEMA [dw] AUTHORIZATION dbo;');
END;
GO