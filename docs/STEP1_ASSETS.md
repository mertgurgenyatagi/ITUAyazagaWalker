# Step 1: Basic Player Setup - Asset Requirements

This document outlines all required assets, components, and placeholders needed for Step 1 of the player system implementation.

## Overview

Step 1 establishes the foundation for the player character with:
- A humanoid player model in T-pose
- Positioning on a flat surface
- Basic locomotion (simple movement without animation blending or interaction systems)
- No camera control

## Required Assets

### 1. Player Model

#### 1.1 Humanoid Character Model
**Type**: 3D Model (FBX or OBJ format)  
**Requirements**:
- Must be in T-pose (arms extended horizontally)
- Humanoid rig structure (standard Unity humanoid format preferred)
- Should be properly scaled for Unity units (recommended: 1.8-2.0 units tall)
- Texture/material support (can be simple placeholder material)

**Placeholder Options**:
- Unity's built-in capsule primitive with extended arms (temporary)
- Free asset store humanoid models (e.g., "Standard Assets Character Controller")
- Simple block-based humanoid made from Unity primitives

**Recommended Specifications**:
- Format: FBX (with animations support for future steps)
- Polygon count: Low to medium (500-3000 triangles for placeholder)
- Texture resolution: 512x512 or 1024x1024 (placeholder)

#### 1.2 Model Import Settings (Unity)
- **Scale Factor**: 1.0 (adjust based on model)
- **Mesh Compression**: Off (for debugging)
- **Read/Write Enabled**: Yes (if script access needed)
- **Rig Tab**:
  - **Animation Type**: Humanoid
  - **Avatar Definition**: Create From This Model
- **Materials Tab**:
  - Material Creation Mode: Standard (or Use External Materials)

### 2. Environment Assets

#### 2.1 Flat Ground/Floor
**Type**: 3D Primitive or Plane  
**Requirements**:
- Flat, horizontal surface
- Large enough to accommodate movement testing (recommended: 20x20 Unity units minimum)
- Visible material (not default gray for easier debugging)

**Implementation**:
- Unity Plane primitive (scale: 10x10x1)
- Or Unity Cube primitive (scaled flat: 20x1x20)

#### 2.2 Ground Material
**Type**: Unity Material  
**Requirements**:
- Simple, visible material (not pure white or black)
- Recommended: Light gray or beige for contrast with player model
- Can be unlit or standard material

### 3. Unity Components

#### 3.1 Player GameObject Hierarchy
```
Player (GameObject)
├── Model (GameObject with MeshRenderer, MeshFilter)
├── PlayerController (GameObject with PlayerController script - to be implemented)
└── (Future: Camera, Animation components)
```

#### 3.2 Required Components for Step 1

**Player GameObject**:
- Transform component (standard)
- CharacterController component (for movement)
  - Settings:
    - Height: ~2.0 units
    - Radius: ~0.5 units
    - Center: (0, 1, 0) approximately
    - Step Offset: 0.3 units (for future stair navigation)

**Model GameObject**:
- Transform component
- MeshRenderer component
- MeshFilter component
- Optional: SkinnedMeshRenderer (if using rigged model)

**Ground GameObject**:
- Transform component
- MeshRenderer component
- MeshFilter component
- BoxCollider or MeshCollider component

#### 3.3 PlayerController Script (To be implemented)
**Location**: `Assets/Scripts/Player/PlayerController.cs`  
**Requirements**:
- Inherits from MonoBehaviour
- References CharacterController component
- Implements basic WASD movement
- Simple velocity-based movement (no animation blending)
- Movement speed variable (recommended: 5.0 units/second)
- No camera rotation code
- No sprint functionality
- No interaction system

**Key Variables**:
```csharp
public float moveSpeed = 5.0f;
private CharacterController controller;
private Vector3 velocity;
```

### 4. Animations

#### 4.1 Step 1 Animation Requirements
**Status**: None required for Step 1  
**Note**: The player model will remain in T-pose during basic movement. Animation blending and movement animations will be added in future steps.

#### 4.2 Future Animation Assets (Documented for reference)
- Idle animation
- Walk animation
- Run animation
- Animation controller with blend trees (for Step 2+)

### 5. Scene Setup

#### 5.1 Scene Configuration
- Create new Unity scene: `Assets/Scenes/Step1_PlayerMovement.unity`
- Scene should contain:
  - Directional Light (standard Unity lighting)
  - Player GameObject with CharacterController
  - Ground/Floor GameObject with collider
  - Main Camera (positioned for third-person view, but not controlled yet)

#### 5.2 Camera Setup (No Control)
- Position camera at fixed position
- Recommended: Behind and above player (e.g., Position: (0, 5, -8), Rotation: (25, 0, 0))
- Camera component with standard settings
- **Note**: Camera rotation controls will be implemented in future steps

#### 5.3 Lighting
- Directional Light (standard Unity scene lighting)
- Shadows: Optional (can be disabled for performance during development)

### 6. Project Structure

```
Assets/
├── Models/
│   ├── Player/
│   │   └── (Player model FBX)
│   └── Environment/
│       └── (Placeholder for future assets)
├── Materials/
│   ├── PlayerMaterial.mat
│   └── GroundMaterial.mat
├── Scripts/
│   └── Player/
│       └── PlayerController.cs (to be implemented)
├── Scenes/
│   └── Step1_PlayerMovement.unity
└── (Future folders for animations, textures, etc.)
```

### 7. Placeholder Assets Checklist

- [ ] Player model (T-pose humanoid or primitive placeholder)
- [ ] Ground plane/cube primitive
- [ ] Basic materials (player and ground)
- [ ] Scene setup with proper hierarchy
- [ ] CharacterController component configured
- [ ] PlayerController script skeleton (empty or basic structure)

### 8. Testing Requirements

#### 8.1 Movement Testing
- Verify WASD keys move player in correct directions
- Verify player maintains position on ground (gravity/ground detection)
- Verify movement speed is appropriate
- Verify player can move in all directions
- Verify movement is smooth and responsive

#### 8.2 Visual Verification
- Player model visible and in T-pose
- Player positioned correctly on ground
- Ground visible and properly sized
- Camera view allows observation of player movement

### 9. Known Limitations (Step 1)

- No camera rotation (fixed camera position)
- No animations (player remains in T-pose)
- No sprint functionality
- No interaction system
- Simple movement only (no advanced locomotion features)
- No stair navigation (will be added later)
- No animation blending

### 10. Next Steps (Post-Step 1)

After Step 1 is complete, future steps will add:
- Mouse-controlled camera rotation
- Player animations (walk, run, idle)
- Animation blending
- Sprint functionality
- Stair navigation
- Interaction system

## Notes

- All assets should be organized in the project structure outlined above
- Use clear naming conventions (e.g., `Player_T_Pose.fbx`, `Ground_Plane.mat`)
- Keep placeholder assets simple but functional
- Document any deviations from this specification in code comments
