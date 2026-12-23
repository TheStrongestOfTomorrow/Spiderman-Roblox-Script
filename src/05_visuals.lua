--======================================================================
-- WEB VISUALS + ZERO-ASSET IMPACT FX (all client-local)
--======================================================================
function handAttachment(hand)
        if not hand or not hand.Parent then return nil end
        local att = Instance.new("Attachment")
        att.Name = "SpideyWebHand"
        att.Parent = hand
        return att
end

function anchorAttachment(part, worldPos)
        if part and part:IsA("BasePart") and part.Anchored and part.Parent then
                local att = Instance.new("Attachment")
                att.Name = "SpideyWebAnchor"
                att.Parent = part
                att.WorldPosition = worldPos
                webMaid:Give(att)
                return att
        end
        local proxy = Instance.new("Part")
        proxy.Name = "SpideyVirtualAnchor"
        proxy.Size = Vector3.new(0.1, 0.1, 0.1)
        proxy.CFrame = CFrame.new(worldPos)
        proxy.Anchored = true
        proxy.CanCollide = false
        proxy.Transparency = 1
        proxy.Parent = FXFolder
        local att = Instance.new("Attachment")
        att.Name = "SpideyWebAnchor"
        att.Parent = proxy
        webMaid:Give(att)
        webMaid:Give(proxy)
        return att
end

function createWebBeam(attachment0, attachment1, opts)
        if not attachment0 or not attachment1 then return nil end
        opts = opts or {}
        local beam = Instance.new("Beam")
        beam.Attachment0 = attachment0
        beam.Attachment1 = attachment1
        beam.Width0 = opts.Width0 or 0.22
        beam.Width1 = opts.Width1 or 0.08
        beam.Color = ColorSequence.new(opts.Color or CONFIG.WebColor)
        beam.LightEmission = opts.LightEmission or 0.35
        beam.LightInfluence = 0
        beam.FaceCamera = true
        beam.Segments = opts.Segments or 12
        if opts.CurveSize0 then beam.CurveSize0 = opts.CurveSize0 end
        if opts.CurveSize1 then beam.CurveSize1 = opts.CurveSize1 end
        beam.Parent = FXFolder
        return beam
end

function releaseWebs()
        webMaid:Cleanup()
end

--// Expanding web-impact flash at anchor points -------------------------
local function expandingRing(pos, normal, color, targetSize, duration)
        if not CONFIG.FXEnabled or not FXFolder or not FXFolder.Parent then return end
        pcall(function()
                local disc = Instance.new("Part")
                disc.Name = "SpideyImpactFX"
                disc.Anchored = true
                disc.CanCollide = false
                disc.CastShadow = false
                disc.TopSurface = Enum.SurfaceType.Smooth
                disc.BottomSurface = Enum.SurfaceType.Smooth
                disc.Size = Vector3.new(0.4, 0.4, 0.08)
                disc.CFrame = CFrame.lookAt(pos, pos + normal)
                disc.Color = color or CONFIG.WebColor
                disc.Material = Enum.Material.Neon
                disc.Transparency = 0.35
                disc.Parent = FXFolder
                fxMaid:Give(disc)

                local tween = TweenService:Create(disc, TweenInfo.new(duration or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Size = Vector3.new(targetSize or 3.5, targetSize or 3.5, 0.08),
                        Transparency = 1,
                })
                tween:Play()
                task.delay((duration or 0.25) + 0.05, function()
                        fxMaid:_release(disc)
                        safeDestroy(disc)
                end)
        end)
end

function webImpactFX(pos, normal)
        expandingRing(pos + normal * 0.12, normal, CONFIG.WebColor, 3.2, 0.22)
end

function shockwaveFX(pos)
        expandingRing(pos + Vector3.new(0, 0.12, 0), Vector3.new(0, 1, 0), CONFIG.WebColor, 14, 0.4)
end
