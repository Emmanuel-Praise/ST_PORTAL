// lib/catuc_AI/syntax_highlighter.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

class SyntaxHighlighter {
  final bool isDark;
  
  SyntaxHighlighter(this.isDark);
  
  // Keywords for different languages
  final List<String> keywords = [
    'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch',
    'class', 'const', 'continue', 'default', 'do', 'else', 'enum', 'extends',
    'false', 'final', 'finally', 'for', 'if', 'import', 'in', 'is', 'new',
    'null', 'return', 'super', 'switch', 'this', 'throw', 'true', 'try',
    'var', 'void', 'while', 'with', 'yield',
    'def', 'lambda', 'pass', 'raise', 'from', 'and', 'or', 'not',
    'function', 'let', 'var', 'const', 'interface', 'implements',
    'public', 'private', 'protected', 'static', 'void', 'int', 'String',
    'bool', 'double', 'List', 'Map', 'Set', 'Future', 'async', 'await',
  ];
  
  final List<String> types = [
    'int', 'double', 'String', 'bool', 'List', 'Map', 'Set', 'dynamic',
    'Object', 'void', 'Future', 'Stream', 'Iterable',
  ];
  
  List<TextSpan> highlight(String code, String language) {
    final lines = code.split('\n');
    final List<TextSpan> spans = [];
    
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      spans.addAll(_highlightLine(line));
      
      if (i < lines.length - 1) {
        spans.add(const TextSpan(text: '\n'));
      }
    }
    
    return spans;
  }
  
  List<TextSpan> _highlightLine(String line) {
    final List<TextSpan> spans = [];
    int position = 0;
    
    // Check for comments first
    if (line.trimLeft().startsWith('//') || 
        line.trimLeft().startsWith('#')) {
      return [TextSpan(
        text: line,
        style: TextStyle(
          color: isDark ? Colors.grey[500] : Colors.grey[600],
          fontStyle: FontStyle.italic,
        ),
      )];
    }
    
    // Split by spaces and operators
    final tokens = _tokenize(line);
    
    for (final token in tokens) {
      if (token.isEmpty) continue;
      
      // Check what type of token this is
      if (_isKeyword(token)) {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: AppColors.primaryBlue,
            fontWeight: FontWeight.bold,
          ),
        ));
      } else if (_isType(token)) {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: isDark ? Colors.cyan[300] : Colors.cyan[700],
            fontWeight: FontWeight.w600,
          ),
        ));
      } else if (_isString(token)) {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: isDark ? Colors.green[300] : Colors.green[700],
          ),
        ));
      } else if (_isNumber(token)) {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: AppColors.primaryYellow.withOpacity(0.9),
            fontWeight: FontWeight.w600,
          ),
        ));
      } else if (_isFunction(token)) {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: isDark ? Colors.purple[300] : Colors.purple[700],
            fontWeight: FontWeight.w600,
          ),
        ));
      } else if (_isOperator(token)) {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: isDark ? Colors.orange[300] : Colors.orange[700],
            fontWeight: FontWeight.bold,
          ),
        ));
      } else {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(
            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          ),
        ));
      }
    }
    
    return spans;
  }
  
  List<String> _tokenize(String line) {
    final List<String> tokens = [];
    String currentToken = '';
    bool inString = false;
    String stringChar = '';
    
    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      
      // Handle strings
      if ((char == '"' || char == "'") && !inString) {
        if (currentToken.isNotEmpty) {
          tokens.add(currentToken);
          currentToken = '';
        }
        inString = true;
        stringChar = char;
        currentToken = char;
        continue;
      } else if (char == stringChar && inString && (i == 0 || line[i - 1] != '\\')) {
        currentToken += char;
        tokens.add(currentToken);
        currentToken = '';
        inString = false;
        continue;
      }
      
      if (inString) {
        currentToken += char;
        continue;
      }
      
      // Handle operators and delimiters
      if (_isDelimiter(char)) {
        if (currentToken.isNotEmpty) {
          tokens.add(currentToken);
          currentToken = '';
        }
        tokens.add(char);
      } else {
        currentToken += char;
      }
    }
    
    if (currentToken.isNotEmpty) {
      tokens.add(currentToken);
    }
    
    return tokens;
  }
  
  bool _isKeyword(String token) {
    return keywords.contains(token.toLowerCase());
  }
  
  bool _isType(String token) {
    return types.contains(token);
  }
  
  bool _isString(String token) {
    return (token.startsWith('"') && token.endsWith('"')) ||
           (token.startsWith("'") && token.endsWith("'"));
  }
  
  bool _isNumber(String token) {
    return double.tryParse(token) != null;
  }
  
  bool _isFunction(String token) {
    return token.endsWith('(') || 
           (token.length > 1 && token[token.length - 1] == '(' && 
            !_isKeyword(token.substring(0, token.length - 1)));
  }
  
  bool _isOperator(String token) {
    return ['+', '-', '*', '/', '=', '==', '!=', '<', '>', '<=', '>=', 
            '&&', '||', '!', '%', '++', '--', '+=', '-=', '*=', '/=',
            '&', '|', '^', '~', '<<', '>>', '?', ':'].contains(token);
  }
  
  bool _isDelimiter(String char) {
    return [' ', '(', ')', '{', '}', '[', ']', ';', ',', '.', ':', 
            '+', '-', '*', '/', '=', '<', '>', '!', '&', '|', '^', 
            '~', '?', '%'].contains(char);
  }
}