-- DropIndex
-- Redundant: the new unique composite index (positionId, candidateId) already serves single-column lookups by positionId.
DROP INDEX "Application_positionId_idx";

-- CreateIndex
CREATE UNIQUE INDEX "Application_positionId_candidateId_key" ON "Application"("positionId", "candidateId");
