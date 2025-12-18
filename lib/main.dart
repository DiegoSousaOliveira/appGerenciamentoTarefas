import 'package:flutter/material.dart';

void main() {
  runApp(const PomodoroTaskManagerApp());
}

class PomodoroTaskManagerApp extends StatelessWidget {
  const PomodoroTaskManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pomodoro Task Manager',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: const TaskManagerScreen(),
    );
  }
}

class Task {
  String id;
  String title;
  String description;
  TaskStatus status;
  int pomodorosCompleted;
  int pomodorosEstimated;

  Task({
    required this.id,
    required this.title,
    required this.description,
    this.status = TaskStatus.todo,
    this.pomodorosCompleted = 0,
    this.pomodorosEstimated = 1,
  });
}

enum TaskStatus { todo, doing, done }

class TaskManagerScreen extends StatefulWidget {
  const TaskManagerScreen({super.key});

  @override
  State<TaskManagerScreen> createState() => _TaskManagerScreenState();
}

class _TaskManagerScreenState extends State<TaskManagerScreen> {
  // Estado do Pomodoro
  int _workDuration = 25 * 60; // 25 minutos em segundos
  int _breakDuration = 5 * 60; // 5 minutos em segundos
  int _currentTime = 25 * 60;
  bool _isRunning = false;
  bool _isWorkSession = true;
  String _currentTaskId = '';

  // Lista de tarefas
  List<Task> _tasks = [];

  // Controladores para adicionar tarefa
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _pomodorosController = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    _loadSampleTasks();
    _currentTime = _workDuration;
  }

  void _loadSampleTasks() {
    setState(() {
      _tasks = [
        Task(
          id: '1',
          title: 'Planejamento do projeto',
          description: 'Definir escopo e requisitos',
          status: TaskStatus.done,
          pomodorosCompleted: 2,
          pomodorosEstimated: 2,
        ),
        Task(
          id: '2',
          title: 'Desenvolver interface',
          description: 'Criar telas principais do app',
          status: TaskStatus.doing,
          pomodorosCompleted: 1,
          pomodorosEstimated: 3,
        ),
        Task(
          id: '3',
          title: 'Implementar lógica do Pomodoro',
          description: 'Timer e estados de sessão',
          status: TaskStatus.todo,
          pomodorosCompleted: 0,
          pomodorosEstimated: 2,
        ),
        Task(
          id: '4',
          title: 'Testes do aplicativo',
          description: 'Testar funcionalidades e corrigir bugs',
          status: TaskStatus.todo,
          pomodorosCompleted: 0,
          pomodorosEstimated: 4,
        ),
      ];
    });
  }

  void _startPomodoro(String taskId) {
    setState(() {
      _isRunning = true;
      _currentTaskId = taskId;
      _currentTime = _isWorkSession ? _workDuration : _breakDuration;
    });

    // Inicia o timer
    _runTimer();
  }

  void _pausePomodoro() {
    setState(() {
      _isRunning = false;
    });
  }

  void _resetPomodoro() {
    setState(() {
      _isRunning = false;
      _currentTime = _isWorkSession ? _workDuration : _breakDuration;
    });
  }

  void _runTimer() {
    if (_isRunning) {
      Future.delayed(const Duration(seconds: 1), () {
        if (_isRunning) {
          setState(() {
            _currentTime--;

            if (_currentTime <= 0) {
              // Tempo acabou
              _isRunning = false;

              if (_isWorkSession) {
                // Sessão de trabalho concluída
                _isWorkSession = false;
                _currentTime = _breakDuration;

                // Incrementar pomodoros completados na tarefa atual
                if (_currentTaskId.isNotEmpty) {
                  int taskIndex = _tasks.indexWhere((task) => task.id == _currentTaskId);
                  if (taskIndex != -1) {
                    _tasks[taskIndex].pomodorosCompleted++;

                    // Verificar se completou todos os pomodoros estimados
                    if (_tasks[taskIndex].pomodorosCompleted >= _tasks[taskIndex].pomodorosEstimated) {
                      _tasks[taskIndex].status = TaskStatus.done;
                    }
                  }
                }

                // Mostrar notificação de pausa
                _showSessionCompleteDialog('Tempo de trabalho concluído! Hora de uma pausa.');
              } else {
                // Pausa concluída
                _isWorkSession = true;
                _currentTime = _workDuration;

                // Mostrar notificação de volta ao trabalho
                _showSessionCompleteDialog('Pausa concluída! Hora de voltar ao trabalho.');
              }
            }
          });

          // Continuar o timer
          _runTimer();
        }
      });
    }
  }

  void _showSessionCompleteDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sessão Concluída'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _addTask() {
    if (_titleController.text.isEmpty) return;

    setState(() {
      _tasks.add(Task(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text,
        description: _descriptionController.text,
        pomodorosEstimated: int.tryParse(_pomodorosController.text) ?? 1,
        status: TaskStatus.todo,
      ));

      // Limpar campos
      _titleController.clear();
      _descriptionController.clear();
      _pomodorosController.text = '1';
    });

    // Fechar o modal
    Navigator.of(context).pop();
  }

  void _moveTask(Task task, TaskStatus newStatus) {
    setState(() {
      task.status = newStatus;

      // Se a tarefa for movida para "doing" e o timer não estiver rodando, podemos iniciar
      if (newStatus == TaskStatus.doing && !_isRunning) {
        _currentTaskId = task.id;
      }

      // Se a tarefa for marcada como done, incrementar pomodoros completados
      if (newStatus == TaskStatus.done) {
        task.pomodorosCompleted = task.pomodorosEstimated;
      }
    });
  }

  void _deleteTask(String taskId) {
    setState(() {
      _tasks.removeWhere((task) => task.id == taskId);
    });
  }

  void _showAddTaskDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adicionar Nova Tarefa'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Título da Tarefa',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descrição (opcional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pomodorosController,
                decoration: const InputDecoration(
                  labelText: 'Pomodoros Estimados',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: _addTask,
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Color _getStatusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return Colors.grey.shade300;
      case TaskStatus.doing:
        return Colors.orange.shade100;
      case TaskStatus.done:
        return Colors.green.shade100;
    }
  }

  String _getStatusText(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return 'A FAZER';
      case TaskStatus.doing:
        return 'FAZENDO';
      case TaskStatus.done:
        return 'CONCLUÍDO';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro Task Manager'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddTaskDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Timer Pomodoro
          Container(
            padding: const EdgeInsets.all(20),
            color: _isWorkSession ? Colors.deepPurple.shade50 : Colors.blue.shade50,
            child: Column(
              children: [
                Text(
                  _isWorkSession ? 'SESSÃO DE TRABALHO' : 'PAUSA',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _isWorkSession ? Colors.deepPurple : Colors.blue,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _formatTime(_currentTime),
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: _isRunning ? _pausePomodoro : () {
                        if (_currentTaskId.isEmpty && _tasks.any((task) => task.status == TaskStatus.doing)) {
                          // Encontrar uma tarefa em progresso para associar ao timer
                          Task? doingTask = _tasks.firstWhere((task) => task.status == TaskStatus.doing);
                          if (doingTask != null) {
                            _currentTaskId = doingTask.id;
                          }
                        }

                        if (_currentTaskId.isEmpty) {
                          // Mostrar alerta para selecionar uma tarefa
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Nenhuma tarefa selecionada'),
                              content: const Text('Selecione uma tarefa em "FAZENDO" para iniciar o Pomodoro.'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: const Text('OK'),
                                ),
                              ],
                            ),
                          );
                          return;
                        }

                        _startPomodoro(_currentTaskId);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isWorkSession ? Colors.deepPurple : Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                          const SizedBox(width: 8),
                          Text(_isRunning ? 'Pausar' : 'Iniciar'),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: _resetPomodoro,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh),
                          SizedBox(width: 8),
                          Text('Resetar'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_currentTaskId.isNotEmpty)
                  Text(
                    'Tarefa atual: ${_tasks.firstWhere((task) => task.id == _currentTaskId, orElse: () => Task(id: '', title: 'Nenhuma', description: '')).title}',
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.grey.shade700,
                    ),
                  ),
              ],
            ),
          ),

          // Tabs para as tarefas
          Expanded(
            child: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  TabBar(
                    indicatorColor: Colors.deepPurple,
                    labelColor: Colors.deepPurple,
                    unselectedLabelColor: Colors.grey,
                    tabs: const [
                      Tab(text: 'A FAZER'),
                      Tab(text: 'FAZENDO'),
                      Tab(text: 'CONCLUÍDO'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Tab A FAZER
                        _buildTaskList(TaskStatus.todo),

                        // Tab FAZENDO
                        _buildTaskList(TaskStatus.doing),

                        // Tab CONCLUÍDO
                        _buildTaskList(TaskStatus.done),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(TaskStatus status) {
    List<Task> filteredTasks = _tasks.where((task) => task.status == status).toList();

    if (filteredTasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Nenhuma tarefa ${_getStatusText(status).toLowerCase()}',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: filteredTasks.length,
      itemBuilder: (context, index) {
        Task task = filteredTasks[index];
        return Card(
          color: _getStatusColor(status),
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            title: Text(
              task.title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                decoration: status == TaskStatus.done ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (task.description.isNotEmpty)
                  Text(
                    task.description,
                    style: const TextStyle(fontSize: 14),
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.timer, size: 14, color: Colors.grey.shade700),
                    const SizedBox(width: 4),
                    Text(
                      '${task.pomodorosCompleted}/${task.pomodorosEstimated} pomodoros',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Botões para mover entre estados
                if (status != TaskStatus.todo)
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.blue.shade700),
                    onPressed: () {
                      TaskStatus newStatus = status == TaskStatus.doing ? TaskStatus.todo : TaskStatus.doing;
                      _moveTask(task, newStatus);
                    },
                  ),

                if (status != TaskStatus.done)
                  IconButton(
                    icon: Icon(Icons.arrow_forward, color: Colors.green.shade700),
                    onPressed: () {
                      TaskStatus newStatus = status == TaskStatus.todo ? TaskStatus.doing : TaskStatus.done;
                      _moveTask(task, newStatus);
                    },
                  ),

                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteTask(task.id),
                ),
              ],
            ),
            onTap: () {
              // Se clicar em uma tarefa "A FAZER", pode mover para "FAZENDO"
              if (status == TaskStatus.todo) {
                _moveTask(task, TaskStatus.doing);
              }
              // Se clicar em uma tarefa "FAZENDO", pode associar ao timer
              else if (status == TaskStatus.doing) {
                setState(() {
                  _currentTaskId = task.id;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Tarefa "${task.title}" selecionada para o Pomodoro'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }
}