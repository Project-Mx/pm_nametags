
ALTER TABLE `users` 
ADD COLUMN IF NOT EXISTS `height` VARCHAR(50) NULL DEFAULT '5\'8"' 
COMMENT 'Player height in feet and inches format (e.g., 5\'8")';

-- Add age column to users table (if it doesn't exist)  
-- This column stores the player's age as an integer
ALTER TABLE `users` 
ADD COLUMN IF NOT EXISTS `age` INT NULL DEFAULT 25 
COMMENT 'Player age in years';

