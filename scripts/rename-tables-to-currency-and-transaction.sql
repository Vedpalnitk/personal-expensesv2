-- Migration: Rename house_settings to currency_settings and house_category to transaction_category
-- This migration renames the tables to better reflect the app's purpose as an individual expense tracker

-- Rename house_settings table to currency_settings
ALTER TABLE house_settings RENAME TO currency_settings;

-- Rename house_category table to transaction_category
ALTER TABLE house_category RENAME TO transaction_category;
