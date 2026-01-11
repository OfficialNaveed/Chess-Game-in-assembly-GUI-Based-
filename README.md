# Chess Game - Assembly Edition

A fully functional chess game written in x86 Assembly (MASM32) with a complete GUI.

## 🎮 Features

- ✅ Complete chess board with 8×8 squares
- ✅ All 6 piece types (Pawn, Rook, Knight, Bishop, Queen, King)
- ✅ Unicode chess symbols (♔♕♖♗♘♙ / ♚♛♜♝♞♟)
- ✅ Legal move validation for all pieces
- ✅ Special moves: Castling, En Passant, Pawn Promotion
- ✅ Check detection
- ✅ Turn-based gameplay
- ✅ Click-to-move interface
- ✅ Visual selection highlighting

## 🚀 Quick Start

### Prerequisites
- ✅ Windows OS
- ✅ MASM32 installed (already at C:\masm32)
- ✅ VS Code (recommended)

### Build and Run

```cmd
# Build the game
ml /c /coff chess.asm && link /SUBSYSTEM:WINDOWS chess.obj

# Run the game
.\chess.exe
```

Or in VS Code: Press `Ctrl+Shift+B`

## 🎯 How to Play

1. **Start the game** - Run `chess.exe`
2. **Select a piece** - Click on any piece (White moves first)
3. **Move the piece** - Click on the destination square
4. **Continue playing** - Turns alternate automatically

### Rules Implemented
- Pawns: Move forward, capture diagonally, double move from start
- Rooks: Move horizontally or vertically
- Knights: L-shaped moves (2+1 squares)
- Bishops: Move diagonally
- Queens: Move in any direction
- Kings: Move one square in any direction
- Castling: King and rook special move
- En Passant: Special pawn capture
- Pawn Promotion: Pawns promote to Queen at end

## 📁 Project Structure

```
Chess (project)/
├── chess.asm                    # Main game source code
├── chess.obj                    # Compiled object file
├── chess.exe                    # Executable game
├── README.md                    # This file
├── ASSEMBLY_SETUP_GUIDE.md      # Complete setup guide
├── QUICK_REFERENCE.md           # Assembly quick reference
├── download_tools.md            # Additional tools to download
├── install_extensions.bat       # VS Code extension installer
└── .vscode/
    ├── tasks.json              # Build tasks
    └── settings.json           # Editor settings
```

## 🔧 Setup Development Environment

### 1. Install VS Code Extensions

Run the batch file:
```cmd
install_extensions.bat
```

Or install manually:
- MASM/TASM (bltg-team.vscode-masm)
- x86 Assembly (13xforever.language-x86-64-assembly)
- ASM Code Lens (maziac.asm-code-lens)
- Hex Editor (ms-vscode.hexeditor)
- Code Runner (formulahendry.code-runner)

### 2. Restart VS Code

Close and reopen VS Code to activate extensions.

### 3. Start Coding!

Open `chess.asm` and press `Ctrl+Shift+B` to build.

## 📚 Documentation

- **ASSEMBLY_SETUP_GUIDE.md** - Complete setup instructions
- **QUICK_REFERENCE.md** - Assembly syntax and commands
- **download_tools.md** - Additional tools and resources

## 🛠️ Build Commands

```cmd
# Assemble only
ml /c /coff chess.asm

# Link (Windows GUI)
link /SUBSYSTEM:WINDOWS chess.obj

# One-line build
ml /c /coff chess.asm && link /SUBSYSTEM:WINDOWS chess.obj

# Build and run
ml /c /coff chess.asm && link /SUBSYSTEM:WINDOWS chess.obj && chess.exe

# Clean
del *.obj
```

## 🐛 Troubleshooting

### Window closes immediately
- Fixed! The game now stays open until you close it.

### Pieces not showing
- Ensure you have Unicode font support
- The game uses "Segoe UI Symbol" font

### Build errors
- Check that MASM32 is installed at C:\masm32
- Ensure ml.exe and link.exe are in your PATH
- See ASSEMBLY_SETUP_GUIDE.md for help

### Game not responding
- Make sure to click within the board area
- Only valid moves are accepted
- Select your own pieces (White/Black based on turn)

## 🎨 Technical Details

### Architecture
- **Language:** x86 Assembly (MASM32 syntax)
- **Platform:** Windows 32-bit
- **GUI:** Win32 API (User32, GDI32, Kernel32)
- **Window Size:** 680×745 pixels
- **Square Size:** 70×70 pixels

### Board Representation
- 8×8 array of bytes
- 0 = Empty square
- 10-15 = White pieces (Pawn, Rook, Knight, Bishop, Queen, King)
- 20-25 = Black pieces (Pawn, Rook, Knight, Bishop, Queen, King)

### Key Procedures
- `GetPieceProc` - Get piece at position
- `SetPieceProc` - Set piece at position
- `ValidateMoveProc` - Check if move is legal
- `ExecuteMoveProc` - Execute a valid move
- `IsInCheckProc` - Check if king is in check
- `DrawBoardProc` - Render the game board

## 📖 Learning Resources

### Assembly Programming
- MASM32 Tutorial: http://www.masm32.com/
- Intel x86 Manual: https://www.intel.com/sdm
- Win32 API Reference: https://docs.microsoft.com/windows/win32/api/

### Books
- "Assembly Language for x86 Processors" by Kip Irvine
- "The Art of Assembly Language" by Randall Hyde
- "Programming from the Ground Up" by Jonathan Bartlett

## 🤝 Contributing

This is an educational project demonstrating:
- Low-level Windows programming
- GUI development in Assembly
- Game logic implementation
- Win32 API usage

Feel free to study, modify, and learn from the code!

## 📝 License

Educational project - Free to use and modify.

## 🎓 Credits

- Developed as a demonstration of Assembly programming
- Uses MASM32 SDK
- Windows API for GUI
- Unicode chess symbols (U+2654 to U+265F)

## 🌟 Features to Add (Future)

- [ ] Checkmate detection
- [ ] Stalemate detection
- [ ] Move history display
- [ ] Undo/Redo functionality
- [ ] New Game button
- [ ] Game timer
- [ ] Save/Load game state
- [ ] AI opponent
- [ ] Sound effects
- [ ] Move animations

---

**Enjoy playing chess in pure Assembly! 🎮♟️**

For questions or issues, refer to the documentation files included in this project.
